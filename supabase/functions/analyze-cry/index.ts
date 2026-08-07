// supabase/functions/analyze-cry/index.ts
//
// Triggered by a Supabase Database Webhook on every INSERT into
// `analysis_jobs` (server-to-server, independent of the Flutter app's
// connection), and also invoked manually from Flutter as a fallback.
//
// Uses Gemini 3.5 Flash NATIVELY (not through an OpenAI-compat shim):
// Gemini 3.5 Flash is multimodal and listens to the audio directly
// (inlineData), so classification is based on actual acoustic analysis
// of the cry.
//
// Output format (matches the in-app UI exactly):
//   causes:    up to 4 possible causes, each with a label + likelihood %,
//              ranked highest first (e.g. Hungry 80%, Sleepy 70%, ...)
//   tips:      1-2 short, actionable tips - derived MOSTLY from cause #1,
//              with a little influence from cause #2
//   reasoning: why the AI thinks so, broken down as frequency / pitch /
//              duration / intensity, plus a short overall conclusion
//
// Env vars (set via `supabase secrets set ...`):
//   GEMINI_API_KEY          -> API key from Google AI Studio
//   GEMINI_MODEL            -> defaults to "gemini-3.5-flash"
//   GEMINI_MAX_OUTPUT_TOKENS -> defaults to 1200. NOTE: on the Gemini
//                               3.x/2.5 series, "thinking" tokens are
//                               billed FROM this same budget before any
//                               actual output is written - they are NOT
//                               separate. gemini-3.5-flash defaults to
//                               "medium" thinking and can't fully disable
//                               it, so the original 350-500 product-spec
//                               range was too tight: thinking ate almost
//                               the whole budget, cutting generation off
//                               mid-JSON (e.g. right after `{"causes":`)
//                               and making JSON.parse fail every time.
//                               See thinkingConfig below - we keep
//                               thinking as low as this model allows, and
//                               size this budget to fit both that plus
//                               the actual ~350-500 token JSON response.
//
// SUPABASE_URL & SUPABASE_SERVICE_ROLE_KEY are auto-injected by Supabase.

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL')!;
const SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const GEMINI_API_KEY = Deno.env.get('GEMINI_API_KEY') ?? '';
const GEMINI_MODEL = Deno.env.get('GEMINI_MODEL') ?? 'gemini-3.5-flash';

const GEMINI_MAX_OUTPUT_TOKENS = Number(
  Deno.env.get('GEMINI_MAX_OUTPUT_TOKENS') ?? '1200',
);

const GEMINI_ENDPOINT =
  `https://generativelanguage.googleapis.com/v1beta/models/${GEMINI_MODEL}:generateContent`;

const CAUSE_LABELS = [
  'Hungry',
  'Sleepy',
  'Uncomfortable (diaper/too hot)',
  'Wants to be held',
  'Colic/bloated',
  'In pain',
  'Bored / needs stimulation',
];

const SYSTEM_PROMPT = `You are an assistant that helps parents understand why
their baby is crying, based PURELY on the acoustic qualities of the audio
(pitch, rhythm, intensity, pauses, frequency) - not on any words, since
babies don't speak.

You may also be given some context about the baby and parents before the
audio (age in months, gender, parent names). If the baby's age is given,
use it to inform how you weight the possible causes - e.g. newborns (0-2
months) cry more often from hunger, discomfort, or wanting to be held;
colic/bloating typically peaks around 2-6 weeks and eases by 3-4 months;
older babies (6+ months) more often cry from boredom or wanting
stimulation. If parent names are given, you may address them naturally in
the tips (e.g. "Bunda/Ayah could try..."). Context is a helpful prior, not
a substitute for what you actually hear - the audio itself is still the
primary evidence. Parent identity has no bearing on the cause
classification itself, only on how the tips are phrased.

Respond with EXACTLY this structure:
1. "causes": exactly 4 possible causes, each one of: ${CAUSE_LABELS.join(', ')}.
   Each has a "percentage" (0-100) representing how likely it is, and the
   4 percentages should reflect your relative confidence (they do not need
   to sum to 100). Rank them from most to least likely.
2. "tips": 1-2 short, practical, reassuring tips a parent can act on right
   now. Base these MOSTLY on cause #1 (the top cause), with only a small
   nod to cause #2 if relevant. Do not address causes #3 or #4 in the tips.
3. "reasoning": explain what you heard, briefly, in these exact fields -
   "frequency", "pitch", "duration", "intensity" (one short phrase each,
   describing that acoustic quality in this specific recording), and a
   "conclusion" (1-2 sentences tying it together and explaining why that
   points to cause #1 specifically).

Keep every field SHORT - this whole response must stay well under ${GEMINI_MAX_OUTPUT_TOKENS} tokens total.`;

const RESPONSE_SCHEMA = {
  type: 'OBJECT',
  properties: {
    causes: {
      type: 'ARRAY',
      items: {
        type: 'OBJECT',
        properties: {
          label: { type: 'STRING', enum: CAUSE_LABELS },
          percentage: { type: 'NUMBER' },
        },
        required: ['label', 'percentage'],
      },
    },
    tips: {
      type: 'ARRAY',
      items: { type: 'STRING' },
    },
    reasoning: {
      type: 'OBJECT',
      properties: {
        frequency: { type: 'STRING' },
        pitch: { type: 'STRING' },
        duration: { type: 'STRING' },
        intensity: { type: 'STRING' },
        conclusion: { type: 'STRING' },
      },
      required: ['frequency', 'pitch', 'duration', 'intensity', 'conclusion'],
    },
  },
  required: ['causes', 'tips', 'reasoning'],
};

Deno.serve(async (req) => {
  try {
    const payload = await req.json();

    // Supports both a Database Webhook payload (record.id) and a manual
    // invoke payload ({ job_id }).
    const jobId: string | undefined = payload.record?.id ?? payload.job_id;
    if (!jobId) {
      return new Response(JSON.stringify({ error: 'job_id not found' }), {
        status: 400,
      });
    }

    const supabase = createClient(SUPABASE_URL, SERVICE_ROLE_KEY);

    const { data: job, error: fetchError } = await supabase
      .from('analysis_jobs')
      .select('*')
      .eq('id', jobId)
      .single();

    if (fetchError || !job) {
      return new Response(JSON.stringify({ error: 'Job not found' }), {
        status: 404,
      });
    }

    // Idempotency guard - both the Database Webhook and Flutter's manual
    // fallback trigger might fire for the same job.
    if (job.status !== 'pending') {
      return new Response(JSON.stringify({ skipped: true, status: job.status }));
    }

    await supabase.from('analysis_jobs').update({ status: 'processing' }).eq(
      'id',
      jobId,
    );

    try {
      const result = await analyzeCryAudio(supabase, job);

      await supabase
        .from('analysis_jobs')
        .update({ status: 'completed', ai_provider: 'gemini', result })
        .eq('id', jobId);

      return new Response(JSON.stringify({ success: true }));
    } catch (aiError) {
      await supabase
        .from('analysis_jobs')
        .update({
          status: 'failed',
          error_message: String(aiError?.message ?? aiError),
        })
        .eq('id', jobId);

      // Refund whatever credits_spent says was taken for this job (reads
      // from the job row itself, so it stays correct even if the flat
      // price in app_settings changes later - see refund_credit() in
      // schema.sql).
      await supabase.rpc('refund_credit', {
        p_user_id: job.user_id,
        p_job_id: jobId,
      });

      return new Response(JSON.stringify({ error: String(aiError) }), {
        status: 500,
      });
    }
  } catch (e) {
    return new Response(JSON.stringify({ error: String(e) }), { status: 500 });
  }
});

async function analyzeCryAudio(
  // deno-lint-ignore no-explicit-any
  supabase: any,
  // deno-lint-ignore no-explicit-any
  job: any,
) {
  const { data: audioBlob, error: downloadError } = await supabase.storage
    .from('cry-audio')
    .download(job.audio_path);
  if (downloadError) throw downloadError;

  const audioBytes = new Uint8Array(await audioBlob.arrayBuffer());
  const base64Audio = base64Encode(audioBytes);
  const mimeType = mimeTypeFor(job.audio_path);
  const contextText = await buildContextText(supabase, job);

  // One retry with a much bigger budget if the first attempt gets cut
  // off (finishReason "MAX_TOKENS") - covers the odd cry recording that
  // needs more reasoning than GEMINI_MAX_OUTPUT_TOKENS allows, without
  // paying that cost on every single request.
  const attempts = [GEMINI_MAX_OUTPUT_TOKENS, GEMINI_MAX_OUTPUT_TOKENS * 2];

  let lastRawText = '';
  for (let i = 0; i < attempts.length; i++) {
    const { rawText, truncated } = await callGemini(
      base64Audio,
      mimeType,
      contextText,
      attempts[i],
    );
    lastRawText = rawText;

    if (truncated && i < attempts.length - 1) {
      console.warn(
        `Gemini response truncated at maxOutputTokens=${attempts[i]}, retrying with ${attempts[i + 1]}`,
      );
      continue;
    }

    try {
      const parsed = JSON.parse(rawText);
      return {
        causes: Array.isArray(parsed.causes) ? parsed.causes : [],
        tips: Array.isArray(parsed.tips) ? parsed.tips : [],
        reasoning: parsed.reasoning ?? {},
      };
    } catch {
      if (i < attempts.length - 1) continue;
      // If Gemini still returns non-JSON after the retry, fail loudly
      // rather than silently showing an empty result - the job goes to
      // 'failed' and gets refunded.
      throw new Error(`Gemini returned invalid JSON: ${lastRawText}`);
    }
  }

  throw new Error(`Gemini returned invalid JSON: ${lastRawText}`);
}

/// Builds a short, plain-text context blurb from the baby's profile
/// (`children` table, via job.child_id) and the account's parent data
/// (`profiles` table, via job.user_id) to prepend before the audio. Both
/// lookups use the service-role client (bypasses RLS - safe here since
/// we're only ever reading data tied to this specific job's own user).
/// Missing/optional fields are just skipped - nothing here is required for
/// the analysis to run, it's purely an accuracy boost when available.
// deno-lint-ignore no-explicit-any
async function buildContextText(supabase: any, job: any): Promise<string> {
  const lines: string[] = [];
  const referenceDate = job.created_at ? new Date(job.created_at) : new Date();

  if (job.child_id) {
    const { data: child } = await supabase
      .from('children')
      .select('name, birth_date, gender')
      .eq('id', job.child_id)
      .maybeSingle();

    if (child) {
      const bits: string[] = [];
      const ageMonths = child.birth_date
        ? monthsBetween(new Date(child.birth_date), referenceDate)
        : null;
      if (ageMonths !== null) bits.push(`${ageMonths} month(s) old`);
      if (child.gender === 'L') bits.push('boy');
      if (child.gender === 'P') bits.push('girl');
      lines.push(
        `Baby: ${child.name || 'unnamed'}${bits.length ? ` (${bits.join(', ')})` : ''}.`,
      );
    }
  }

  const { data: profile } = await supabase
    .from('profiles')
    .select('parent_name')
    .eq('id', job.user_id)
    .maybeSingle();

  if (profile?.parent_name) {
    lines.push(`Parent: ${profile.parent_name}.`);
  }

  return lines.join(' ');
}

function monthsBetween(from: Date, to: Date): number {
  let months = (to.getFullYear() - from.getFullYear()) * 12 +
    (to.getMonth() - from.getMonth());
  if (to.getDate() < from.getDate()) months--;
  return Math.max(0, months);
}

async function callGemini(
  base64Audio: string,
  mimeType: string,
  contextText: string,
  maxOutputTokens: number,
): Promise<{ rawText: string; truncated: boolean }> {
  const instructionText = contextText
    ? `Context: ${contextText}\nListen to this baby cry recording and classify it.`
    : 'Listen to this baby cry recording and classify it.';

  const response = await fetch(`${GEMINI_ENDPOINT}?key=${GEMINI_API_KEY}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
      contents: [
        {
          role: 'user',
          parts: [
            { text: instructionText },
            { inlineData: { mimeType, data: base64Audio } },
          ],
        },
      ],
      generationConfig: {
        responseMimeType: 'application/json',
        responseSchema: RESPONSE_SCHEMA,
        maxOutputTokens,
        // Deterministic sampling - same audio + same context should give
        // the same causes/percentages/reasoning every time instead of
        // drifting between calls (e.g. Hungry 80% vs 85%, or the #2/#3
        // causes swapping order on identical input). temperature: 0
        // always picks the highest-probability token instead of sampling,
        // which removes nearly all of that run-to-run variance. Note:
        // this makes results reproducible, not more "correct" - it does
        // not change how accurate the model's classification actually is,
        // just how consistent repeated calls on the same input are.
        temperature: 0,
        // Gemini 3.5 Flash can't fully disable thinking, but this keeps
        // it as low as the model allows so most of maxOutputTokens is
        // left for the actual JSON output instead of internal reasoning.
        // Only ONE of thinkingLevel/thinkingBudget may be set at a time -
        // the API returns 400 INVALID_ARGUMENT if both are present, so
        // thinkingBudget is deliberately left out here. Note: this
        // assumes GEMINI_MODEL stays on the Gemini 3.x family - the 2.5
        // series uses thinkingBudget instead and doesn't support
        // thinkingLevel, so if GEMINI_MODEL is ever switched to a 2.5
        // model this would need to change accordingly.
        thinkingConfig: { thinkingLevel: 'low' },
      },
    }),
  });

  if (!response.ok) {
    throw new Error(`Gemini request failed: ${await response.text()}`);
  }

  const json = await response.json();
  const candidate = json.candidates?.[0];
  const rawText = candidate?.content?.parts?.[0]?.text ?? '{}';
  const truncated = candidate?.finishReason === 'MAX_TOKENS';

  return { rawText, truncated };
}

function mimeTypeFor(path: string): string {
  if (path.endsWith('.webm')) return 'audio/webm';
  if (path.endsWith('.m4a')) return 'audio/mp4';
  if (path.endsWith('.wav')) return 'audio/wav';
  if (path.endsWith('.mp3')) return 'audio/mpeg';
  return 'audio/webm';
}

function base64Encode(bytes: Uint8Array): string {
  let binary = '';
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary);
}
