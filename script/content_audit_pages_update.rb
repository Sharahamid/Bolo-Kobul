# Content check of 2 Jan 2027: corrects the Admin-written pages (FAQ, Terms of Use,
# Privacy Policy, Precautionary Measures, About) in English and Bangla.
#   - facts that no longer match how the site works (Kobul days, declined Kobuls,
#     free butterflies, what opens after a Kobul, deleting an account, menu names)
#   - grammar, spelling and unclear legal sentences
#   - one name for things: aamarPay, প্রজাপতি, Privacy Policy, Wedding Shopping List
#   - the BK+ questions in the FAQ get their own line, so they open and close like the rest
#   - the shared mini biodata link is explained in the FAQ and the Privacy Policy
#
#   Check only (changes nothing, lists every change it would make):
#     RAILS_ENV=production bundle exec rails runner script/content_audit_pages_update.rb
#   Apply (saves a backup file in your home folder first):
#     APPLY=1 RAILS_ENV=production bundle exec rails runner script/content_audit_pages_update.rb
#
# Safe to run twice: text that is already corrected is left alone.

require 'json'

S = '[\s\u00A0]+'   # any spacing, incl. non-breaking spaces
A = %q(['’])        # straight or curly apostrophe
Q = %q(["“”])       # straight or curly double quote

# A sentence written as plain text, matched with any spacing, apostrophe or quote style
def L(text)
  Regexp.new(text.split(/(\s+)/).map do |part|
    next S if part.match?(/\A\s+\z/)
    Regexp.escape(part).gsub(/['’]/, A).gsub(/["“”]/, Q)
  end.join)
end

# [name, pattern, replacement, skip when the text already has this]. Rules marked GENERIC are word swaps that may find nothing.
RULES = [
  # ---------- FAQ ----------
  ['Kobul days (EN)', L('(currently 7)'), '(currently 15)'],
  ['Then comes (EN)', L('Then come the 2nd Kobul'), 'Then comes the 2nd Kobul'],
  ['Decline button (EN)', L('Tap Reject.'), 'Tap Decline.'],
  ['Unblock path (EN)', L('Log in and go to Privacy Settings → Block List, then tap'),
   'Log in and open Blocked Profiles from the menu (or Privacy Settings → Blocked & hidden profiles), then tap'],
  ['Unblock path (BN)', L('লগইন করে গোপনীয়তা সেটিংস → ব্লক তালিকা-তে যান এবং'),
   'লগইন করে মেনু থেকে “ব্লক করা প্রোফাইল” খুলুন (অথবা গোপনীয়তা সেটিংস → ব্লক ও লুকানো প্রোফাইল), তারপর'],
  ['Cards question (EN)', L('What types of credit cards are accepted for payment?'), 'Which cards can I pay with?'],
  ['Cards answer (EN)', L('We accept all Master and Visa credit cards.'), 'We accept Visa and Mastercard debit and credit cards.'],
  ['Cards question (BN)', L('পেমেন্টের জন্য কোন ধরনের ক্রেডিট কার্ড গ্রহণ করা হয়?'), 'কোন কোন কার্ড দিয়ে পেমেন্ট করা যায়?'],
  ['Cards answer (BN)', L('আমরা সব মাস্টার ও ভিসা ক্রেডিট কার্ড গ্রহণ করি।'), 'আমরা ভিসা ও মাস্টারকার্ডের ডেবিট ও ক্রেডিট কার্ড গ্রহণ করি।'],
  ['Card safety question (EN)', L('Is the online Debit/Credit Card payment system secured on Bolo Kobul?'), 'Is paying by card on Bolo Kobul safe?'],
  ['Card safety answer (EN)', /Yes,#{S}100%#{S}Secure!.*?at#{S}any#{S}time\./m,
   "Yes. You enter your card details on aamarPay's secure payment page, not on Bolo Kobul. The connection is encrypted (HTTPS), and Bolo Kobul never sees or stores your card number, PIN or password."],
  ['Card safety question (BN)', L('বলো কবুলে অনলাইন ডেবিট/ক্রেডিট কার্ড পেমেন্ট কি নিরাপদ?'), 'বলো কবুলে কার্ডে পেমেন্ট কি নিরাপদ?'],
  ['Card safety answer (BN)', /হ্যাঁ,#{S}১০০%#{S}নিরাপদ!.*?সংরক্ষণ#{S}করি#{S}না।/m,
   'হ্যাঁ। কার্ডের তথ্য আপনি আমারপে (aamarPay)-র নিরাপদ পেমেন্ট পেজে দেন, বলো কবুলে নয়। সংযোগটি এনক্রিপ্ট করা (HTTPS), এবং বলো কবুল কখনো আপনার কার্ড নম্বর, পিন বা পাসওয়ার্ড দেখে না বা সংরক্ষণ করে না।'],
  ['Payment email (EN)', L('We will notify you via email, once we receive the payment.'), 'We will email you as soon as we receive the payment.'],
  ['Refund answer (EN)', /Since#{S}Bolo#{S}Kobul#{S}allows#{S}its#{S}Members.*?unused#{S}butterflies#{S}or#{S}services\./m,
   'Bolo Kobul always shows the price and asks you to confirm before you pay, so payments are generally not refunded. Unused butterflies and services are not refunded either (see Terms 3.5). If you paid but did not get what you bought, write to support@bolokobul.com with your order details.'],
  ['Refund answer (BN)', /বলো#{S}কবুল#{S}অন্য#{S}সদস্যদের#{S}সঙ্গে#{S}চ্যাট#{S}বা#{S}যেকোনো#{S}সেবার#{S}জন্য.*?টাকা#{S}ফেরত#{S}চাওয়া#{S}যাবে#{S}না।/m,
   'পেমেন্টের আগে বলো কবুল সবসময় দাম দেখায় এবং আপনার নিশ্চিতকরণ নেয়, তাই সাধারণত টাকা ফেরত দেওয়া হয় না। অব্যবহৃত প্রজাপতি বা সেবার টাকাও ফেরত দেওয়া হয় না (শর্তাবলি ৩.৫ দেখুন)। পেমেন্ট করেও কেনা জিনিস না পেলে অর্ডারের বিবরণসহ support@bolokobul.com এ লিখুন।'],
  ['Error report intro (EN)', L('We are sorry that you are facing an error while trying to use our services. We urge you to report this error to our Customer Support, with the following details:'),
   'Sorry about that! Please report the error to our Customer Support with these details:'],
  ['Error URL (EN)', L('The URL, that leads to the error'), 'The web address (URL) where the error appears'],
  ['Cookie ads (EN)', L('and make content improvements and targeted advertising.'), 'and improve our content.'],
  ['Cookie ads (BN)', L('এবং বিষয়বস্তু উন্নত করা ও নির্দিষ্ট বিজ্ঞাপন দেখাতে সাহায্য করে।'), 'এবং বিষয়বস্তু উন্নত করতে সাহায্য করে।'],
  ['Cookie preference (EN)', L('to keep track of your personal preference.'), 'to remember your preferences.'],
  ['Cookie necessary (EN)', L('Please note that the use of cookies is a necessary part of the Bolo Kobul technology and are necessary if you wish to access the website.'),
   'Please note that cookies are a necessary part of how Bolo Kobul works, and you need them to use the website.'],
  ['Cookie interests (EN)', L('specific to your Interests'), 'that matches your interests'],
  ['Block how (EN)', L('Use the Block button on their request or chat.'), 'Use “Report & Block” from the three-dot menu (⋮) on their profile or chat.'],
  ['Block how (BN)', L('তাঁর অনুরোধ বা চ্যাটে ব্লক বোতাম ব্যবহার করুন।'), 'তাঁর প্রোফাইল বা চ্যাটের তিন-বিন্দু মেনু (⋮) থেকে “রিপোর্ট ও ব্লক” ব্যবহার করুন।'],
  ['What opens (BN)', /দুজনেই#{S}একে#{S}অপরের#{S}ছবি,#{S}শিক্ষা,#{S}পেশা,#{S}পরিবার#{S}ও#{S}#{Q}নিজের#{S}সম্পর্কে#{Q}#{S}দেখতে#{S}পান।#{S}এর#{S}আগে#{S}শুধু#{S}প্রাথমিক#{S}তথ্য#{S}দেখা#{S}যায়।/,
   'আপনাদের দুজনের জন্য প্রাইভেট চ্যাট চালু হয়, আর একে অপরের বাকি ছবি ও প্রতিষ্ঠানের নাম দেখতে পান। ঠিকানা ও পরিবারের সদস্যদের নাম কখনো দেখানো হয় না। শিক্ষা, পেশা, পারিবারিক তথ্য ও “নিজের সম্পর্কে” শুরু থেকেই সব সদস্য দেখতে পান।'],
  ['Declined Kobul (BN)', L('চ্যাট খোলে না, আর আপনার প্রজাপতি ফেরত আসে।'), 'চ্যাট খোলে না, আর প্রজাপতিটি খরচ হয়ে যায় (ফেরত আসে না)।'],
  ['Free butterflies (BN)', L('নতুন সদস্যরা যোগ দিলেই ফ্রি প্রজাপতি পান'), 'শুধু নিজের জন্য প্রোফাইল খোলা সদস্যরা (Created for: Self) যোগ দিলে ফ্রি প্রজাপতি পান'],
  ['Section title (EN)', L('Contacting & responding to Members on Bolo Kobul'), 'Contacting and Responding to Members'],
  ['Section title (BN)', L('বলো কবুলে সদস্যদের সঙ্গে যোগাযোগ ও সাড়া দেওয়া'), 'সদস্যদের সঙ্গে যোগাযোগ ও সাড়া দেওয়া'],
  ['Section title 2 (EN)', /\ATechnical#{S}issues\z/, 'Technical Issues'],

  # ---------- Terms of Use ----------
  ['Opening line (EN)', L('Bolo Kobul believes that you will experience, enjoy, and participate in the various services and features on our website.'),
   'We hope you enjoy the services and features of Bolo Kobul.'],
  ['Opening line (BN)', L('বলো কবুল বিশ্বাস করে, আমাদের ওয়েবসাইটের বিভিন্ন সেবা ও সুবিধা আপনি উপভোগ করবেন এবং তাতে অংশ নেবেন।'),
   'আমরা আশা করি বলো কবুলের সেবা ও সুবিধাগুলো আপনার ভালো লাগবে।'],
  ['Other persons (EN)', L('alludes to any person other than yourself.'), 'alludes to any person other than yourself or the Candidate.'],
  ['Other persons (BN)', L('(ii) আপনি ছাড়া অন্য কোনো ব্যক্তিকে'), '(ii) আপনি বা ক্যান্ডিডেট ছাড়া অন্য কোনো ব্যক্তিকে'],
  ['One profile per NID (EN)', /You#{S}may#{S}create#{S}only#{S}one#{S}Candidate#{S}Profile#{S}per#{S}NID.*?Following#{S}rules#{S}apply#{S}for#{S}profile#{S}creation:/m,
   "Each NID can be used for only one Candidate Profile. A Candidate Profile describes the person for whom a match is being sought; if you create profiles on behalf of others, each one uses that person's own NID. The following rules apply to profile creation:"],
  ['Screening (EN)', L("does not in any way screen its Users's activites, nor does Bolo Kobul inquire into the backgrounds of its Users or attempt to verify the statements of its Users."),
   "does not screen every User's activities, and apart from the optional ID check for the Verified badge, does not routinely look into the backgrounds of its Users or check the statements of its Users."],
  ['Screening (BN)', L('বলো কবুল কোনোভাবেই ব্যবহারকারীদের কার্যকলাপ যাচাই করে না, ব্যবহারকারীদের পটভূমি খোঁজ করে না বা তাদের বক্তব্য যাচাইয়ের চেষ্টা করে না।'),
   'বলো কবুল প্রত্যেক ব্যবহারকারীর কার্যকলাপ যাচাই করে না, এবং ভেরিফায়েড ব্যাজের ঐচ্ছিক পরিচয় যাচাই ছাড়া সাধারণত ব্যবহারকারীদের পটভূমি খোঁজ করে না বা তাদের বক্তব্য যাচাই করে না।'],
  ['Contact details (EN)', L('until or otherwise felt necessity by Bolo Kobul.'), 'unless Bolo Kobul considers it necessary.'],
  ['Kobul section (EN)', L('If it is not answered by then, it closes and the sender gets the butterflies back.'),
   'If it is not answered by then, it closes and the sender gets the butterflies back. If the receiver declines it, the butterfly counts as used and is not returned. The sender can cancel it while it is unanswered and get the butterflies back.',
   /If the receiver declines it/],
  ['Kobul section (BN)', L('এর মধ্যে উত্তর না এলে এটি বন্ধ হয়ে যায় এবং প্রেরক বাটারফ্লাই ফেরত পান।'),
   'এর মধ্যে উত্তর না এলে এটি বন্ধ হয়ে যায় এবং প্রেরক প্রজাপতি ফেরত পান। প্রাপক প্রত্যাখ্যান করলে প্রজাপতিটি খরচ হয়ে যায়, ফেরত আসে না। উত্তর আসার আগে প্রেরক কবুলটি বাতিল করে প্রজাপতি ফেরত নিতে পারেন।',
   /প্রাপক প্রত্যাখ্যান করলে/],
  ['Shared biodata (EN)', L('You can look for the right bride or groom knowing your information is safe and confidential.'),
   'When a member shares a profile with someone they trust, the shared mini biodata shows no names, phone numbers, email addresses, photos or full address (only the city and country), carries the Profile ID of the member who shared it, and stops working after 3 days. You can look for the right bride or groom knowing your information is safe and confidential.',
   /mini biodata/],
  ['Shared biodata (BN)', L('আপনার তথ্য নিরাপদ ও গোপন জেনে নিশ্চিন্তে উপযুক্ত পাত্র বা পাত্রী খুঁজতে পারেন।'),
   'কোনো সদস্য বিশ্বস্ত কারো সঙ্গে কোনো প্রোফাইল শেয়ার করলে শেয়ার করা মিনি বায়োডাটায় কোনো নাম, ফোন নম্বর, ইমেইল ঠিকানা, ছবি বা পূর্ণ ঠিকানা থাকে না (শুধু শহর ও দেশ), এতে শেয়ারকারীর প্রোফাইল আইডি থাকে, এবং ৩ দিন পর লিংকটি আর কাজ করে না। আপনার তথ্য নিরাপদ ও গোপন জেনে নিশ্চিন্তে উপযুক্ত পাত্র বা পাত্রী খুঁজতে পারেন।',
   /মিনি বায়োডাটা/],
  ['Deleting (EN)', L('delete their profiles whenever they wish by logging in and opening Account Settings.'),
   'delete their account whenever they wish from Privacy Settings → Account Settings → Delete Account.'],
  ['Deleting 2 (EN)', L('Profiles will be deleted with immediate effect.'),
   'The account is hidden from other members straight away and erased permanently after 30 days (the deletion can be cancelled within those 30 days).'],
  ['Deleting 3 (EN)', L('Email requested profile will be deleted within 24hrs.'), 'We process email requests within 30 days.'],
  ['Deleting (BN)', L('সদস্যরা যখন খুশি নিজের প্রোফাইলে লগইন করে সেটিংস থেকে প্রোফাইল মুছে ফেলতে পারেন।'),
   'সদস্যরা যখন খুশি গোপনীয়তা সেটিংস → অ্যাকাউন্ট সেটিংস → অ্যাকাউন্ট মুছে ফেলুন থেকে অ্যাকাউন্ট মুছে ফেলতে পারেন।'],
  ['Deleting 2 (BN)', L('প্রোফাইল সঙ্গে সঙ্গে মুছে ফেলা হবে।'),
   'অ্যাকাউন্টটি সঙ্গে সঙ্গে অন্য সদস্যদের কাছ থেকে লুকিয়ে যায় এবং ৩০ দিন পর স্থায়ীভাবে মুছে যায় (এই ৩০ দিনের মধ্যে বাতিল করা যায়)।'],
  ['Deleting 3 (BN)', L('ইমেইলে অনুরোধ করা প্রোফাইল ২৪ ঘণ্টার মধ্যে মুছে ফেলা হবে।'), 'ইমেইলের অনুরোধ আমরা ৩০ দিনের মধ্যে কার্যকর করি।'],
  ['VAT not GST (EN)', L('tax (including GST)'), 'tax (including VAT)'],
  ['VAT not GST (BN)', L('কর (জিএসটিসহ)'), 'কর (ভ্যাটসহ)'],
  ['Any Bolo Kobul (EN)', L('Under no circumstances shall any Bolo Kobul be liable'), 'Under no circumstances shall Bolo Kobul be liable'],
  ['Minimum age (EN)', L('(p) you are over 18. All members of our websites are required to be over 18.'),
   '(p) you are at least 18 years old (21 for men). All members of our website must meet these minimum ages.'],
  ['Minimum age (BN)', L('(ত) আপনার বয়স ১৮-এর বেশি। আমাদের ওয়েবসাইটের সব সদস্যের বয়স ১৮-এর বেশি হতে হবে।'),
   '(ত) আপনার বয়স কমপক্ষে ১৮ বছর (পুরুষদের ২১ বছর)। আমাদের ওয়েবসাইটের সব সদস্যকে এই ন্যূনতম বয়স পূরণ করতে হবে।'],
  ['Courts (EN)', L('The terms of this contract are exclusively based on and subject to law. You hereby consent to the exclusive jurisdiction and venue of courts will be decided in all disputes arising out of or relating to the use of this website.'),
   'You agree that the courts of Bangladesh have exclusive jurisdiction over all disputes arising out of or relating to the use of this website.'],
  ['Courts (BN)', L('এই চুক্তির শর্তাবলি সম্পূর্ণভাবে আইনের ওপর ভিত্তি করে এবং আইনের অধীন। এই ওয়েবসাইট ব্যবহার থেকে উদ্ভূত বা এর সঙ্গে সম্পর্কিত সব বিরোধে আদালতের একক এখতিয়ার ও স্থান নির্ধারিত হবে — এতে আপনি এতদ্বারা সম্মতি দিচ্ছেন।'),
   'এই ওয়েবসাইট ব্যবহার থেকে উদ্ভূত বা এর সঙ্গে সম্পর্কিত সব বিরোধে বাংলাদেশের আদালতের একক এখতিয়ার থাকবে — এতে আপনি সম্মতি দিচ্ছেন।'],

  # ---------- Privacy Policy ----------
  ['Profile details (EN)', L('you require that you provide additional personal details'), 'you need to provide additional personal details'],
  ['Your rights (EN)', /You#{S}have#{S}the#{S}right#{S}to#{S}share#{S}and#{S}access#{S}your#{S}personal#{S}information.*?for#{S}sharing#{S}your#{S}personal#{S}information#{S}at#{S}any#{S}point#{S}of#{S}time\./m,
   'Subject to applicable laws, you have the right at any time to access your personal information, to withdraw your consent to sharing it, and to have it erased.'],
  ['Request by email (EN)', L('please submit a request form by sending an email to'), 'please send an email to'],
  ['Partners products (EN)', L("Bolo Kobul and its partners products and services"), "Bolo Kobul and its partners' products and services"],
  ['Its own policy (EN)', L('Each partner operates under their own privacy policy.'), 'Each partner operates under its own privacy policy.'],
  ['Analytics cookies (EN)', L('We do not control the use of cookies by third parties.'),
   "Google Analytics, which we use to understand how the site is used, sets its own cookies under Google's privacy policy."],
  ['Analytics cookies (BN)', L('তৃতীয় পক্ষের কুকি ব্যবহার আমরা নিয়ন্ত্রণ করি না।'),
   'সাইট কীভাবে ব্যবহৃত হয় বুঝতে আমরা গুগল অ্যানালিটিক্স ব্যবহার করি, যা গুগলের গোপনীয়তা নীতি অনুযায়ী নিজস্ব কুকি রাখে।'],

  # ---------- Precautionary Measures ----------
  ['Screened (EN)', L('Every profile is screened for inappropriate content.'), 'Our team checks profiles and every report for inappropriate content.'],
  ['Screened (BN)', L('অনুপযুক্ত বিষয়বস্তুর জন্য প্রতিটি প্রোফাইল যাচাই করা হয়।'), 'অনুপযুক্ত বিষয়বস্তুর জন্য আমাদের টিম প্রোফাইল ও প্রতিটি অভিযোগ যাচাই করে।'],
  ['Pressure (EN)', L('pressurize you'), 'pressure you'],
  ['Block option (EN)', L('has a Block option (three-dot menu on the profile card).'), 'has a “Report & Block” option (the three-dot menu ⋮ on the profile or profile card).'],
  ['Block option (BN)', L('ব্লক অপশন আছে (প্রোফাইল কার্ডের তিন-বিন্দু মেনুতে)।'), '“রিপোর্ট ও ব্লক” অপশন আছে (প্রোফাইল বা প্রোফাইল কার্ডের তিন-বিন্দু মেনুতে ⋮)।'],
  ['Scammer title (EN)', L('Symptoms of a Scamster'), 'Signs of a Scammer'],
  ['Scammer (EN)', /\bscamster\b/i, 'scammer'],
  ['Reappears (EN)', L('Disappears mysteriously from the website, and then reappears again'), 'Disappears from the website for a while, then suddenly reappears'],
  ['About self (EN)', L('Provides inconsistent descriptions about self'), 'Describes themselves differently at different times'],
  ['Their family (EN)', L('Avoids introducing you to his/her family and friends'), 'Avoids introducing you to their family and friends'],
  ['Abroad (EN)', L('Claims to be overseas Bangladeshi in urgent need'), 'Claims to be a Bangladeshi living abroad who urgently needs money'],
  ['Photos (EN)', L('Profile photos look too professional or stolen from social media'), 'Profile photos look too professional or seem taken from social media'],

  # ---------- About ----------
  ['Dash (EN)', L('planning your dream wedding - securely and effortlessly.'), 'planning your dream wedding, securely and effortlessly.'],
  ['Directory (EN)', /Bolo#{S}Kobul#{A}s#{S}exclusive#{S}Directory#{S}of#{S}trusted#{S}vendors#{S}-#{S}event#{S}planners,#{S}photographers,#{S}caterers,#{S}makeup#{S}artists,#{S}and#{S}venues#{S}-/,
   "Bolo Kobul's Wedding Shopping List of checked wedding businesses (event planners, photographers, caterers, makeup artists and venues),"],
  ['Directory (BN)', L('বলো কবুলের বিশ্বস্ত সেবাদাতাদের বিশেষ ডিরেক্টরি'), 'বলো কবুলের ওয়েডিং শপিং লিস্টে যাচাই করা বিয়ের সেবাদাতাদের তালিকা'],
  ['Algorithms (EN)', L('Our advanced algorithms ensure privacy, control, and the most suitable matches, empowering you'),
   'Match suggestions based on your preferences, privacy from the very first step and full control over who you talk to empower you'],
  ['Algorithms (BN)', L('আমাদের উন্নত অ্যালগরিদম গোপনীয়তা, নিয়ন্ত্রণ এবং সবচেয়ে উপযুক্ত ম্যাচ নিশ্চিত করে, যাতে'),
   'আপনার পছন্দ অনুযায়ী ম্যাচের সুপারিশ, প্রথম ধাপ থেকেই গোপনীয়তা, আর কার সঙ্গে কথা বলবেন তার পূর্ণ নিয়ন্ত্রণ — যাতে'],
  ['Curated directory (EN)', L('our curated Directory helps you plan'), 'our Wedding Shopping List helps you plan'],
  ['Curated directory (BN)', L('আমাদের বাছাই করা ডিরেক্টরি'), 'আমাদের ওয়েডিং শপিং লিস্ট'],
  ['Table wedding (EN)', L('Built-in wedding directory'), 'Built-in Wedding Shopping List'],
  ['Table wedding (BN)', L('বিয়ের ডিরেক্টরি এক জায়গাতেই'), 'ওয়েডিং শপিং লিস্ট এক জায়গাতেই'],
  ['Table privacy (EN)', L('You control who sees your profile'), 'Your name, number and address stay private'],
  ['Table privacy (BN)', L('কে আপনার প্রোফাইল দেখবে, তা আপনিই ঠিক করেন'), 'আপনার নাম, নম্বর ও ঠিকানা গোপন থাকে'],
  ['Table safety (EN)', L('Report & Block on every profile'), 'Phone-verified members, Verified badge, Report & Block'],
  ['Table safety (BN)', L('প্রতিটি প্রোফাইলে রিপোর্ট ও ব্লক'), 'ফোন যাচাই করা সদস্য, ভেরিফায়েড ব্যাজ, রিপোর্ট ও ব্লক'],
  ['Table reach (EN)', L('Phone-verified members, ID-verified badge'), 'Members across Bangladesh and abroad'],
  ['Table reach (BN)', L('ফোন যাচাই করা সদস্য, আইডি যাচাইয়ের ব্যাজ'), 'বাংলাদেশ ও প্রবাসের সদস্য'],
  ['How we work (EN)', /\AHow#{S}we#{S}do\z/, 'How we work'],
  ['How we work (BN)', /\Aআমরা#{S}কীভাবে#{S}করি\z/, 'আমরা কীভাবে কাজ করি'],

  # ---------- One name for things (GENERIC: may find nothing) ----------
  ['GENERIC aamarPay', /AamarPay/, 'aamarPay'],
  ['GENERIC প্রজাপতি', /বাটারফ্লাই/, 'প্রজাপতি'],
  ['GENERIC Privacy Policy (EN)', /Privacy#{S}Statement/, 'Privacy Policy'],
  ['GENERIC this Privacy Policy (EN)', /this#{S}privacy#{S}statement/, 'this Privacy Policy'],
  ['GENERIC গোপনীয়তা নীতি (BN)', /গোপনীয়তা#{S}বিবৃতি/, 'গোপনীয়তা নীতি'],
  ['GENERIC Delete Account (BN)', /অ্যাকাউন্ট#{S}মুছুন/, 'অ্যাকাউন্ট মুছে ফেলুন'],
  ['GENERIC menu names (BN)', /প্রাইভেসি#{S}সেটিংস/, 'গোপনীয়তা সেটিংস'],
  ['GENERIC menu names 2 (BN)', /ডিলিট#{S}অ্যাকাউন্ট/, 'অ্যাকাউন্ট মুছে ফেলুন']
].freeze

BN_DIGITS = ->(s) { s.tr('0123456789', '০১২৩৪৫৬৭৮৯') }

# New paragraphs: [model, field, text that marks where they go (after its paragraph),
# text that means they are already there, HTML]
INSERTS = [
  ['Faq', 'content', /Strangers#{S}can#{A}t#{S}message#{S}you\./, /mini biodata/i,
   '<p><strong>Can I share a profile with my family?</strong></p>' \
   '<p>Yes. Tap “Share with someone you trust” on a profile to send a link on WhatsApp. It opens a one-page mini biodata without logging in. ' \
   'It never shows names, phone numbers, email addresses, photos or the full address (only the city and country). It carries your Profile ID, so it is clear who shared it, and the link stops working after 3 days.</p>'],
  ['Faq', 'content_bn', /অপরিচিত#{S}কেউ#{S}আপনাকে#{S}মেসেজ#{S}করতে#{S}পারে#{S}না।/, /মিনি বায়োডাটা/,
   '<p><strong>পরিবারের সঙ্গে কোনো প্রোফাইল শেয়ার করা যায়?</strong></p>' \
   '<p>হ্যাঁ। প্রোফাইলে “বিশ্বস্ত কারও সঙ্গে শেয়ার করুন” চেপে হোয়াটসঅ্যাপে লিংক পাঠান। লগইন ছাড়াই এক পাতার মিনি বায়োডাটা খোলে। ' \
   'এতে কখনো নাম, ফোন নম্বর, ইমেইল ঠিকানা, ছবি বা পূর্ণ ঠিকানা থাকে না (শুধু শহর ও দেশ)। এতে আপনার প্রোফাইল আইডি থাকে, তাই কে শেয়ার করেছেন বোঝা যায়, আর ৩ দিন পর লিংকটি আর কাজ করে না।</p>'],
  ['PrivacyPolicy', 'content', /When#{S}a#{S}device#{S}stops#{S}accepting#{S}notifications,#{S}we#{S}delete#{S}its#{S}address\./, /mini biodata/i,
   '<p><strong>Shared mini biodata (“Share with someone you trust”).</strong> A member can share a profile as a link, for example on WhatsApp, so that family members can see it without logging in. ' \
   'The link opens a one-page mini biodata image. It never shows names, phone numbers, email addresses, photos or the full address (only the city and country), and it is watermarked with the Profile ID of the member who shared it. ' \
   'The link stops working after 3 days, and straight away if either account is deactivated or deleted, or if one of the two members blocks the other.</p>'],
  ['PrivacyPolicy', 'content_bn', /কোনো#{S}ডিভাইস#{S}নোটিফিকেশন#{S}নেওয়া#{S}বন্ধ#{S}করলে#{S}আমরা#{S}তার#{S}ঠিকানা#{S}মুছে#{S}ফেলি।/, /মিনি বায়োডাটা/,
   '<p><strong>শেয়ার করা মিনি বায়োডাটা (“বিশ্বস্ত কারও সঙ্গে শেয়ার করুন”)।</strong> কোনো সদস্য একটি প্রোফাইল লিংক হিসেবে শেয়ার করতে পারেন, যেমন হোয়াটসঅ্যাপে, যাতে পরিবারের সদস্যরা লগইন ছাড়াই দেখতে পারেন। ' \
   'লিংকটি এক পাতার একটি মিনি বায়োডাটা ছবি খোলে। এতে কখনো নাম, ফোন নম্বর, ইমেইল ঠিকানা, ছবি বা পূর্ণ ঠিকানা থাকে না (শুধু শহর ও দেশ), এবং যিনি শেয়ার করেছেন তাঁর প্রোফাইল আইডির জলছাপ থাকে। ' \
   'লিংকটি ৩ দিন পর আর কাজ করে না, আর কোনো অ্যাকাউন্ট নিষ্ক্রিয় বা মুছে ফেলা হলে অথবা দুজনের একজন অন্যজনকে ব্লক করলে সঙ্গে সঙ্গে বন্ধ হয়ে যায়।</p>']
].freeze

MODELS = [Faq, TermsOfUse, PrivacyPolicy, PrecautionaryMeasure, About].freeze
TEXT_FIELDS = %w[title title_bn content_type content_type_bn].freeze
HTML_FIELDS = %w[content content_bn].freeze
apply = ENV['APPLY'] == '1'
used = Hash.new(0)

def swap(text, used, bangla)
  out = RULES.reduce(text) do |t, (name, re, rep, skip)|
    next t if skip && t.match?(skip)
    n = t.gsub(re, rep)
    used[name] += 1 if n != t
    n
  end
  # Bangla pages: sub-section numbers such as 2.2.1 in Bangla digits
  out = out.sub(/\A(\s*)(\d+(?:\.\d+)+)(?=[\s\u00A0])/) { "#{$1}#{BN_DIGITS.call($2)}" } if bangla
  out
end

# A FAQ paragraph such as "<p><strong>Question?</strong> Answer</p>" becomes two
# paragraphs, so the question opens and closes like the others
def split_questions(frag)
  count = 0
  frag.css('p').each do |p|
    first = p.children.find { |c| !(c.text? && c.text.strip.empty?) }
    next unless first && first.element? && %w[strong b].include?(first.name)
    q = first.text.strip
    next unless q.match?(/[?？]\z/)
    rest = p.children.to_a.drop_while { |c| c != first }.drop(1)
    next if rest.all? { |c| c.text.strip.empty? }
    qp = Nokogiri::XML::Node.new('p', frag.document)
    qp.add_child(first.dup)
    p.add_previous_sibling(qp)
    first.remove
    p.children.first.content = p.children.first.text.lstrip if p.children.first&.text?
    count += 1
  end
  count
end

updates = []
report = []
MODELS.each do |model|
  model.find_each do |rec|
    title = CGI.unescapeHTML((rec['title'] || rec['content_type']).to_s).squish
    TEXT_FIELDS.each do |field|
      next unless rec.has_attribute?(field) && rec[field].present?
      new_text = swap(rec[field].to_s, used, false)
      next if new_text == rec[field].to_s
      updates << [rec, field, new_text]
      report << "CHANGE   #{model.name} / #{title} (#{field})\n   was:  #{rec[field]}\n   now:  #{new_text}"
    end
    HTML_FIELDS.each do |field|
      next unless rec.has_attribute?(field)
      html = rec[field].to_s
      next if html.blank?
      bangla = field.end_with?('_bn')
      frag = Nokogiri::HTML::DocumentFragment.parse(html)
      changed = false
      frag.xpath('.//text()').each do |node|
        old = node.text
        new = swap(old, used, bangla)
        next if new == old
        node.content = new
        changed = true
        report << "CHANGE   #{model.name} / #{title} (#{bangla ? 'Bangla' : 'English'})\n   was:  #{old.squish[0, 400]}\n   now:  #{new.squish[0, 400]}"
      end
      if model == Faq && (n = split_questions(frag)).positive?
        changed = true
        report << "LAYOUT   #{model.name} / #{title} (#{bangla ? 'Bangla' : 'English'}): #{n} question(s) put on their own line"
      end
      INSERTS.each do |m, f, anchor, already, add|
        next unless m == model.name && f == field
        next if frag.text.match?(already)
        node = frag.xpath('.//text()').find { |t| t.text.match?(anchor) }
        next unless node
        block = node.ancestors.find { |a| %w[p li div].include?(a.name) } || node
        block.add_next_sibling(Nokogiri::HTML::DocumentFragment.parse(add))
        changed = true
        used["INSERT #{m} #{f}"] += 1
        report << "ADD      #{model.name} / #{title} (#{bangla ? 'Bangla' : 'English'}): #{Nokogiri::HTML(add).text.squish[0, 200]}"
      end
      updates << [rec, field, frag.to_html] if changed
    end
  end
end

puts report
puts
missing = RULES.map(&:first).reject { |n| n.start_with?('GENERIC') || used[n].positive? }
missing += INSERTS.map { |m, f, *| "INSERT #{m} #{f}" }.reject { |n| used[n].positive? }
if missing.any?
  puts 'Not found (already corrected, or worded differently on the live page):'
  missing.each { |n| puts "   - #{n}" }
  puts
end

records = updates.map(&:first).uniq
puts "#{records.size} section(s) would change (#{report.size} edit(s))."
if records.empty?
  puts 'Nothing to change: the pages are already up to date.'
elsif !apply
  puts 'Nothing was changed. To save these changes, run the same command with APPLY=1 at the start.'
else
  backup = File.expand_path("~/content_audit_pages_backup_#{Time.now.strftime('%Y%m%d_%H%M%S')}.json")
  File.write(backup, JSON.pretty_generate(records.map do |r|
    { model: r.class.name, id: r.id, fields: (TEXT_FIELDS + HTML_FIELDS).select { |f| r.has_attribute?(f) }.index_with { |f| r[f] } }
  end))
  puts "Backup saved: #{backup}"

  ActiveRecord::Base.transaction do
    updates.group_by(&:first).each do |rec, list|
      list.each { |_, field, value| rec[field] = value }
      rec.save!(validate: false)
    end
  end
  puts "Done: #{records.size} section(s) updated."
end
