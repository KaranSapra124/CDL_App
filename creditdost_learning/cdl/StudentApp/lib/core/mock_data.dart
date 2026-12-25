// Static content for screens. Case studies, courses, profile, tickets and notifications come from the
// backend (see core/app_state.dart).

const kIndianStates = [
  'Andhra Pradesh', 'Assam', 'Bihar', 'Chhattisgarh', 'Delhi', 'Goa', 'Gujarat', 'Haryana',
  'Himachal Pradesh', 'Jharkhand', 'Karnataka', 'Kerala', 'Madhya Pradesh', 'Maharashtra', 'Odisha',
  'Punjab', 'Rajasthan', 'Tamil Nadu', 'Telangana', 'Uttar Pradesh', 'Uttarakhand', 'West Bengal', 'Other',
];

/// Same codes and names as the backend's portal.Languages. Used before sign-in, when the
/// /languages endpoint cannot be called yet.
const kLanguageChoices = <(String, String)>[
  ('en', 'English'), ('hi', 'Hindi'), ('bn', 'Bengali'), ('ta', 'Tamil'), ('te', 'Telugu'),
  ('mr', 'Marathi'), ('gu', 'Gujarati'), ('kn', 'Kannada'), ('ml', 'Malayalam'), ('pa', 'Punjabi'),
];

const kTicketTopics = ['Video not playing', 'Payment issue', 'Case study / report', 'Certificate', 'Other'];

const faqItems = <(String, String)>[
  ('Can I change the video language later?',
      'Yes. Open any video and tap the language button, or tap Change language on the Class tab. Your progress is kept.'),
  ('How does the price work?',
      'The full course is ₹5,000 + GST. Pay once and every video is unlocked.'),
  ('Where do I pay?',
      'Use the Pay now bar on the Class tab, tap any locked video, or open the Payment tab. All go to the same secure checkout.'),
  ('Can I get a refund?', 'No. Payments are final once made, so please watch the free demo first.'),
  ('How do I get my certificate?',
      'Finish all the paid videos in order and the certificate is ready. There is no test.'),
  ('Are case studies free?', 'Yes, all case studies are free for everyone.'),
];
