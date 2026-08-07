-- Update legal_documents content (Terms of Use & Privacy Policy) to
-- English.
--
-- Run this once in the Supabase SQL Editor against your existing
-- project - it upserts on doc_type, so it just overwrites the two rows
-- that are already there (no need to re-run the whole schema.sql).
--
-- schema.sql has also been updated with this same English content, so
-- a brand-new project seeded from schema.sql will get English copy
-- from the start - this file is only needed to update a project that
-- was already seeded with the old Indonesian copy.
--
-- Still contains the same [Developer / Business Entity Name] and
-- [support email] placeholders as before - fill those in for both
-- documents before shipping.

insert into legal_documents (doc_type, title, version, content_html)
values (
  'terms_of_use',
  'Terms of Use',
  '1.0',
  $html$
<h2>1. Acceptance of Terms</h2>
<p>By creating an account, opening, or using the <b>Baby Translator</b> app ("App", "Service"), you confirm that you have read, understood, and agree to be bound by these Terms of Use and our Privacy Policy. If you do not agree, please do not use the App.</p>
<p>The Service is provided by <b>[Developer / Business Entity Name]</b> ("we", "us", "Service Provider").</p>

<h2>2. About the Service</h2>
<p>Baby Translator lets you record or upload audio of a baby's cry, which is then analyzed using a third-party artificial intelligence (AI) model to estimate the likely cause of the cry (e.g. hunger, sleepiness, discomfort) along with general suggestions.</p>
<p>Analysis results are generated automatically by the AI system based on sound characteristics (pitch, intensity, duration, rhythm) and are an <b>estimate only</b>, not the result of a clinical examination.</p>

<h2>3. Eligibility &amp; User Accounts</h2>
<ul>
  <li>This App is intended for use by parents or guardians aged 18 years or older.</li>
  <li>Child data (name, date of birth, gender) entered into the App is provided voluntarily by the parent/guardian to create a helper profile, not a separate account belonging to the child.</li>
  <li>You are responsible for keeping your account credentials confidential and for all activity that occurs through your account.</li>
</ul>

<h2>4. Audio Recordings &amp; User Content</h2>
<p>When you record or upload audio of a baby's cry, you grant us a limited license to store, process, and transmit that audio to third-party AI providers solely to generate the analysis within the App. Audio content is stored in a private folder accessible only by your own account.</p>

<h2>5. AI Credits, Purchases &amp; Free Trial</h2>
<ul>
  <li>Every new account receives a number of free AI Credits upon first signing up.</li>
  <li>Additional credits can be purchased through Credit Packs processed via the App Store / Google Play.</li>
  <li>AI Credit purchases are consumable and generally <b>non-refundable</b>, except where otherwise required by law or app store policy.</li>
</ul>

<h2>6. Medical Disclaimer &amp; Limitation of Liability</h2>
<div style="background-color:#FDECEA;padding:12px;">
<p><b style="color:#E8615A;">Not a medical device.</b> Baby Translator does not diagnose, treat, or prevent any medical condition. If your baby cries persistently, appears unwell, or you feel concerned, <b>contact a doctor, midwife, or other qualified medical professional immediately.</b> In an emergency, contact your local emergency services.</p>
</div>
<p>To the extent permitted by applicable law, the Service is provided "as is" without warranties of any kind. We are not responsible for any loss arising from decisions made based on AI analysis results.</p>

<h2>7. Prohibited Conduct</h2>
<ul>
  <li>Uploading content that is unlawful or that violates the privacy of a third party.</li>
  <li>Attempting to access other users' data or interfering with system security.</li>
  <li>Misusing the AI Credits system, including payment fraud.</li>
</ul>

<h2>8. Intellectual Property</h2>
<p>All rights in the App, including code, design, and trademarks, belong to <b>[Developer / Business Entity Name]</b>.</p>

<h2>9. Account Termination</h2>
<p>You may stop using the App and request account deletion at any time. We reserve the right to suspend accounts that violate these Terms of Use.</p>

<h2>10. Changes to the Service &amp; These Terms</h2>
<p>We may update these Terms of Use from time to time. Material changes will be communicated within the App.</p>

<h2>11. Governing Law</h2>
<p>These Terms of Use are governed by the laws of the Republic of Indonesia.</p>

<h2>12. Contact</h2>
<p>Questions about these Terms of Use can be sent to <b>[support email]</b>.</p>
$html$
)
on conflict (doc_type) do update
  set title = excluded.title,
      content_html = excluded.content_html,
      version = excluded.version;

insert into legal_documents (doc_type, title, version, content_html)
values (
  'privacy_policy',
  'Privacy Policy',
  '1.0',
  $html$
<h2>1. Introduction</h2>
<p>This Privacy Policy explains how <b>[Developer / Business Entity Name]</b> ("we", "us") collects, uses, stores, and protects your data when you use the Baby Translator app.</p>

<h2>2. Data We Collect</h2>
<ul>
  <li><b>Account data</b> - email, display name, password (encrypted).</li>
  <li><b>Parent data</b> - father's/mother's name &amp; date of birth (optional, independent).</li>
  <li><b>Child data</b> - name, date of birth, gender (optional).</li>
  <li><b>Audio content</b> - recorded or uploaded baby cry audio.</li>
  <li><b>Analysis results</b> - estimated cry cause &amp; technical audio data.</li>
  <li><b>Credit &amp; transaction data</b> - AI Credits balance, purchase history.</li>
  <li><b>Reminders</b> - titles, notes, and times of reminders you create.</li>
</ul>

<h2>3. How We Use Your Data</h2>
<ul>
  <li>Running core features - processing audio recordings into AI analysis results.</li>
  <li>Personalization - showing your child's name, age, and relevant reminders.</li>
  <li>Managing your AI Credits balance and purchases.</li>
  <li>Security - detecting suspicious activity.</li>
</ul>

<h2>4. Sharing Data with Third Parties</h2>
<p>We do not sell your personal data. Data is shared, on a limited basis, with:</p>
<ul>
  <li><b>Supabase</b> - database, authentication, and audio file storage.</li>
  <li><b>Google Gemini API</b> - processes audio recordings for cry analysis.</li>
  <li><b>RevenueCat</b> - manages AI Credits purchases.</li>
  <li><b>App Store / Google Play</b> - processes payments.</li>
</ul>

<h2>5. Children's Data &amp; Privacy</h2>
<p>This App is not intended for direct use by children. Child data is entered only voluntarily by a parent/guardian to personalize features within the App.</p>

<h2>6. Data Storage &amp; Security</h2>
<ul>
  <li>Row Level Security (RLS) is enabled - each user can only access their own data.</li>
  <li>Audio files are stored in a private storage bucket, separated per account.</li>
  <li>Data connections are encrypted (HTTPS/TLS).</li>
</ul>

<h2>7. Data Retention</h2>
<p>Data is retained for as long as your account remains active. If your account is deleted, your personal data, child data, audio, and analysis history will be deleted within a reasonable period, except for data we are required to retain longer for legal obligations.</p>

<h2>8. Your Rights Over Your Data</h2>
<ul>
  <li>Access the personal data we store about you.</li>
  <li>Correct inaccurate data.</li>
  <li>Delete your account along with related data.</li>
  <li>Withdraw consent at any time.</li>
</ul>

<h2>9. International Data Transfers</h2>
<p>Our infrastructure providers (Supabase, Google Gemini, RevenueCat) may process data on servers located outside Indonesia, under adequate data protection standards.</p>

<h2>10. Changes to This Policy</h2>
<p>We may update this Privacy Policy from time to time. Material changes will be communicated within the App.</p>

<h2>11. Contact</h2>
<p>Questions about privacy can be sent to <b>[support email]</b>.</p>
$html$
)
on conflict (doc_type) do update
  set title = excluded.title,
      content_html = excluded.content_html,
      version = excluded.version;
