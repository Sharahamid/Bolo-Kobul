# Updates the Admin-written pages (FAQ, Precautionary Measures, Privacy Policy,
# Terms of Use) to the 3 Kobul journey decided on 31 Dec 2026:
#   1st Kobul (Kobul to Talk)   - accepted Kobul opens a private chat
#   2nd Kobul (Kobul to Commit) - both agree to take it forward
#   3rd Kobul (Kobul for Life)  - the final yes to the marriage proposal
# It also removes the old "tick the box for the candidate's permission" wording
# (that tick box was removed from registration).
#
# Only the exact sentences listed below are changed, in English and Bangla.
#
#   Check only (changes nothing):
#     RAILS_ENV=production bundle exec rails runner script/kobul_pages_update.rb
#   Apply (saves a backup file in your home folder first):
#     APPLY=1 RAILS_ENV=production bundle exec rails runner script/kobul_pages_update.rb
#
# Nothing is saved unless every sentence is found.

require 'json'

OPS = [
  # ---------------- FAQ: How It Works ----------------
  [Faq, 'How It Works', :en,
   %q(Send a 1st Kobul to someone you like; if they accept, you both see each other's photos and full details.),
   %q(Send a Kobul to someone you like. If they accept, a private chat opens for you both, and you can see each other's other photos and family members' names.)],
  [Faq, 'How It Works', :en,
   %q(Send a 2nd Kobul; if they accept, chat opens. Phone numbers are never shown.),
   %q(Get to know each other in chat (phone numbers are never shown). Then come the 2nd Kobul, when you both agree to take it forward, and the 3rd Kobul, the final yes to the marriage proposal.)],
  [Faq, 'How It Works', :en,
   %q(How long does a 1st Kobul wait for an answer?),
   %q(How long does a Kobul wait for an answer?)],
  [Faq, 'How It Works', :en,
   %q(A 1st Kobul stays open),
   %q(A Kobul stays open)],
  [Faq, 'How It Works', :en,
   %q( 2nd Kobuls do not expire.),
   %q()],
  [Faq, 'How It Works', :en,
   %q(and chat opens free once both Kobuls are accepted.),
   %q(and chat opens free as soon as a Kobul is accepted.)],

  [Faq, 'How It Works', :bn,
   %q(পছন্দের কাউকে ১ম কবুল পাঠান; তিনি গ্রহণ করলে দুজনেই একে অপরের ছবি ও পূর্ণ তথ্য দেখতে পাবেন।),
   %q(পছন্দের কাউকে কবুল পাঠান। তিনি গ্রহণ করলে আপনাদের দুজনের জন্য প্রাইভেট চ্যাট চালু হয়, আর একে অপরের বাকি ছবি ও পরিবারের সদস্যদের নাম দেখতে পান।)],
  [Faq, 'How It Works', :bn,
   %q(২য় কবুল পাঠান; গ্রহণ করলে চ্যাট চালু হয়। ফোন নম্বর কখনো দেখানো হয় না।),
   %q(চ্যাটে একে অপরকে জানুন (ফোন নম্বর কখনো দেখানো হয় না)। এরপর ২য় কবুল – যখন দুজনেই সম্পর্কটি এগিয়ে নিতে রাজি হন, আর ৩য় কবুল – বিয়ের প্রস্তাবে চূড়ান্ত হ্যাঁ।)],
  [Faq, 'How It Works', :bn,
   %q(১ম কবুল কতদিন উত্তরের অপেক্ষায় থাকে?),
   %q(একটি কবুল কতদিন উত্তরের অপেক্ষায় থাকে?)],
  [Faq, 'How It Works', :bn,
   %q(১ম কবুল নির্দিষ্ট কয়েক দিন খোলা থাকে),
   %q(কবুল নির্দিষ্ট কয়েক দিন খোলা থাকে)],
  [Faq, 'How It Works', :bn,
   %q( ২য় কবুলের মেয়াদ শেষ হয় না।),
   %q()],
  [Faq, 'How It Works', :bn,
   %q(আর দুটি কবুল গ্রহণ হলে চ্যাটও ফ্রি।),
   %q(আর কবুল গ্রহণ হলেই চ্যাটও ফ্রি।)],

  # ---------------- FAQ: Registering and Profile Creation ----------------
  [Faq, 'Registering and Profile Creation', :en,
   %q(and tick the box confirming you have their permission,),
   %q(and make sure you have their permission,)],
  [Faq, 'Registering and Profile Creation', :bn,
   %q(এবং টিক দিয়ে নিশ্চিত করুন যে তাঁর অনুমতি আছে,),
   %q(এবং নিশ্চিত হয়ে নিন যে তাঁর অনুমতি আছে,)],

  # ---------------- FAQ: Photographs ----------------
  [Faq, 'Photographs', :en,
   %q(Only members whose 1st Kobul you accept, or who accept yours. Others see your profile without photos.),
   %q(Members can see your main profile photo. Your other photos are shown only to members whose Kobul you accept, or who accept yours.)],
  [Faq, 'Photographs', :bn,
   %q(শুধু যাঁদের ১ম কবুল আপনি গ্রহণ করেছেন, অথবা যাঁরা আপনার ১ম কবুল গ্রহণ করেছেন। অন্যরা ছবি ছাড়া আপনার প্রোফাইল দেখেন।),
   %q(সদস্যরা আপনার প্রধান প্রোফাইল ছবি দেখতে পান। বাকি ছবিগুলো শুধু তাঁরাই দেখেন, যাঁদের কবুল আপনি গ্রহণ করেছেন বা যাঁরা আপনার কবুল গ্রহণ করেছেন।)],

  # ---------------- FAQ: Contacting & responding ----------------
  [Faq, 'Contacting & responding to Members on Bolo Kobul', :en,
   %q(Send a 1st Kobul. When they accept, send a 2nd Kobul; when that is accepted, chat opens. Strangers can never message you.),
   %q(Send a Kobul. When they accept, a private chat opens for you both. Strangers can never message you.)],
  [Faq, 'Contacting & responding to Members on Bolo Kobul', :en,
   %q(Tap Reject. For a 1st Kobul the sender gets their butterflies back. If you do nothing, a 1st Kobul closes on its own after the set number of days.),
   %q(Tap Reject, and the sender gets their butterflies back. If you do nothing, the Kobul closes on its own after the set number of days.)],
  [Faq, 'Contacting & responding to Members on Bolo Kobul', :en,
   %q(Yes, from Requests Sent (1st Kobul) or Chat Requests Sent (2nd Kobul). Butterflies come back for a 1st Kobul, not for a 2nd Kobul.),
   %q(Yes, from Requests Sent, as long as it has not been answered yet. Your butterflies come back.)],
  [Faq, 'Contacting & responding to Members on Bolo Kobul', :bn,
   %q(১ম কবুল পাঠান। তিনি গ্রহণ করলে ২য় কবুল পাঠান; সেটি গ্রহণ হলে চ্যাট চালু হয়।),
   %q(কবুল পাঠান। তিনি গ্রহণ করলে আপনাদের দুজনের জন্য প্রাইভেট চ্যাট চালু হয়।)],
  [Faq, 'Contacting & responding to Members on Bolo Kobul', :bn,
   %q(“প্রত্যাখ্যান” চাপুন। ১ম কবুলের ক্ষেত্রে প্রেরক বাটারফ্লাই ফেরত পান। কিছু না করলে নির্দিষ্ট দিন পর ১ম কবুল নিজেই বন্ধ হয়ে যায়।),
   %q(“প্রত্যাখ্যান” চাপুন, প্রেরক বাটারফ্লাই ফেরত পাবেন। কিছু না করলে নির্দিষ্ট দিন পর কবুলটি নিজেই বন্ধ হয়ে যায়।)],
  [Faq, 'Contacting & responding to Members on Bolo Kobul', :bn,
   %q(হ্যাঁ, পাঠানো অনুরোধ (১ম কবুল) বা পাঠানো চ্যাট অনুরোধ (২য় কবুল) থেকে। ১ম কবুলের বাটারফ্লাই ফেরত আসে, ২য় কবুলের নয়।),
   %q(হ্যাঁ, উত্তর আসার আগে পর্যন্ত পাঠানো অনুরোধ থেকে বাতিল করতে পারেন। বাটারফ্লাই ফেরত আসে।)],

  # ---------------- FAQ: Chat ----------------
  [Faq, 'Chat', :en,
   %q(Only members with whom both the 1st and the 2nd Kobul have been accepted.),
   %q(Anyone whose Kobul you accepted, or who accepted yours.)],
  [Faq, 'Chat', :bn,
   %q(শুধু যাঁদের সাথে ১ম ও ২য় দুটি কবুলই গ্রহণ হয়েছে।),
   %q(যাঁর কবুল আপনি গ্রহণ করেছেন, অথবা যিনি আপনার কবুল গ্রহণ করেছেন।)],

  # ---------------- FAQ: Kobuls, Butterflies & Privacy ----------------
  [Faq, 'Kobuls, Butterflies & Privacy', :en,
   %q(There are two steps. A 1st Kobul asks to see their full profile. A 2nd Kobul asks to start chatting.),
   %q(On Bolo Kobul, the journey has three Kobuls: the 1st Kobul (Kobul to Talk) opens a private chat once it is accepted; the 2nd Kobul (Kobul to Commit) is when you both agree to take it forward; and the 3rd Kobul (Kobul for Life) is the final yes to the marriage proposal.)],
  [Faq, 'Kobuls, Butterflies & Privacy', :en,
   %q(What opens after a 1st Kobul is accepted?),
   %q(What opens when a Kobul is accepted?)],
  [Faq, 'Kobuls, Butterflies & Privacy', :en,
   %q(You both see each other's photos, education, work, family details and "About Me". Before that, only the basic details are shown.),
   %q(A private chat opens for you both, and you can see each other's other photos, company name and family members' names. Education, work, family details and "About Me" are visible to all members from the start.)],
  [Faq, 'Kobuls, Butterflies & Privacy', :en,
   %q(What opens after a 2nd Kobul is accepted?),
   %q(What are the 2nd and 3rd Kobuls?)],
  [Faq, 'Kobuls, Butterflies & Privacy', :en,
   %q(Chat opens, so you can message each other on Bolo Kobul. Phone numbers are never shown. Share yours in chat only when you are comfortable.),
   %q(After getting to know each other in chat, the 2nd Kobul is when you both agree to take it forward. The 3rd Kobul is the final yes to the marriage proposal – the Kobul that leads to the wedding day. Phone numbers are never shown in chat; share yours only when you are comfortable.)],
  [Faq, 'Kobuls, Butterflies & Privacy', :en,
   %q(For a 1st Kobul, yes. Your butterfly is held),
   %q(Yes. Your butterfly is held)],
  [Faq, 'Kobuls, Butterflies & Privacy', :en,
   %q( For a 2nd Kobul, the butterflies are not returned if it is declined or canceled.),
   %q()],
  [Faq, 'Kobuls, Butterflies & Privacy', :en,
   %q(What happens if my 2nd Kobul is declined?),
   %q(What happens if my Kobul is declined?)],
  [Faq, 'Kobuls, Butterflies & Privacy', :en,
   %q(Chat does not open, and the 1st Kobul connection is removed too. You both stop seeing each other's photos and full details.),
   %q(Chat does not open, and your butterfly comes back. You can keep looking for other matches.)],
  [Faq, 'Kobuls, Butterflies & Privacy', :en,
   %q(Only members whose 1st Kobul you accept, or who accept yours. Everyone else sees your profile without photos.),
   %q(Members can see your main profile photo. Your other photos are shown only to members whose Kobul you accept, or who accept yours.)],
  [Faq, 'Kobuls, Butterflies & Privacy', :en,
   %q(Chat only opens after you have both accepted a 1st and a 2nd Kobul.),
   %q(Chat only opens after a Kobul between you has been accepted.)],

  [Faq, 'Kobuls, Butterflies & Privacy', :bn,
   %q(এর দুটি ধাপ। ১ম কবুল দিয়ে তাঁর পূর্ণ প্রোফাইল দেখার অনুরোধ করেন। ২য় কবুল দিয়ে চ্যাট শুরুর অনুরোধ করেন।),
   %q(বলো কবুলে যাত্রাটি তিন কবুলের: ১ম কবুল (আলাপের কবুল) গৃহীত হলে প্রাইভেট চ্যাট খোলে; ২য় কবুল (অঙ্গীকারের কবুল) হলো দুজনের সম্পর্কটি এগিয়ে নেওয়ার সম্মতি; আর ৩য় কবুল (জীবনের কবুল) হলো বিয়ের প্রস্তাবে চূড়ান্ত হ্যাঁ।)],
  [Faq, 'Kobuls, Butterflies & Privacy', :bn,
   %q(১ম কবুল গৃহীত হলে কী খোলে?),
   %q(কবুল গৃহীত হলে কী খোলে?)],
  [Faq, 'Kobuls, Butterflies & Privacy', :bn,
   %q(২য় কবুল গৃহীত হলে কী খোলে?),
   %q(২য় ও ৩য় কবুল কী?)],
  [Faq, 'Kobuls, Butterflies & Privacy', :bn,
   %q(চ্যাট খোলে, তাই বলো কবুলে একে অপরকে মেসেজ করতে পারেন। ফোন নম্বর কখনো দেখানো হয় না। স্বস্তি বোধ করলে তবেই চ্যাটে নিজের নম্বর দিন।),
   %q(চ্যাটে একে অপরকে জানার পর, ২য় কবুল হলো দুজনের সম্পর্কটি এগিয়ে নেওয়ার সম্মতি। ৩য় কবুল হলো বিয়ের প্রস্তাবে চূড়ান্ত হ্যাঁ – যে কবুল নিয়ে যায় বিয়ের দিন পর্যন্ত। চ্যাটে ফোন নম্বর কখনো দেখানো হয় না; স্বস্তি বোধ করলে তবেই নিজের নম্বর দিন।)],
  [Faq, 'Kobuls, Butterflies & Privacy', :bn,
   %q(১ম কবুলের ক্ষেত্রে হ্যাঁ। উত্তরের অপেক্ষায়),
   %q(হ্যাঁ। উত্তরের অপেক্ষায়)],
  [Faq, 'Kobuls, Butterflies & Privacy', :bn,
   %q( ২য় কবুলের ক্ষেত্রে প্রত্যাখ্যান বা বাতিল হলে প্রজাপতি ফেরত হয় না।),
   %q()],
  [Faq, 'Kobuls, Butterflies & Privacy', :bn,
   %q(আমার ২য় কবুল প্রত্যাখ্যাত হলে কী হয়?),
   %q(আমার কবুল প্রত্যাখ্যাত হলে কী হয়?)],
  [Faq, 'Kobuls, Butterflies & Privacy', :bn,
   %q(চ্যাট খোলে না, এবং ১ম কবুলের সংযোগও মুছে যায়। দুজনেই আর একে অপরের ছবি ও পূর্ণ তথ্য দেখতে পান না।),
   %q(চ্যাট খোলে না, আর আপনার প্রজাপতি ফেরত আসে। আপনি অন্য ম্যাচ খোঁজা চালিয়ে যেতে পারেন।)],
  [Faq, 'Kobuls, Butterflies & Privacy', :bn,
   %q(শুধু সেই সদস্যরা, যাঁদের ১ম কবুল আপনি গ্রহণ করেছেন বা যাঁরা আপনারটা গ্রহণ করেছেন। বাকিরা আপনার প্রোফাইল ছবি ছাড়া দেখেন।),
   %q(সদস্যরা আপনার প্রধান প্রোফাইল ছবি দেখতে পান। বাকি ছবিগুলো শুধু তাঁরাই দেখেন, যাঁদের কবুল আপনি গ্রহণ করেছেন বা যাঁরা আপনার কবুল গ্রহণ করেছেন।)],
  [Faq, 'Kobuls, Butterflies & Privacy', :bn,
   %q(দুজনে ১ম ও ২য় কবুল গ্রহণ করলে তবেই চ্যাট খোলে।),
   %q(আপনাদের মধ্যে কবুল গ্রহণ হলে তবেই চ্যাট খোলে।)],

  # ---------------- Precautionary Measures ----------------
  [PrecautionaryMeasure, 'Getting to Know Someone', :en,
   %q(Chat only opens after both 1st and 2nd Kobuls are accepted.),
   %q(Chat only opens after a Kobul between you is accepted.)],
  [PrecautionaryMeasure, 'Getting to Know Someone', :bn,
   %q(১ম ও ২য় দুটি কবুলই গ্রহণ হওয়ার পরই কেবল চ্যাট চালু হয়।),
   %q(আপনাদের মধ্যে কবুল গ্রহণ হওয়ার পরই কেবল চ্যাট চালু হয়।)],

  # ---------------- Privacy Policy ----------------
  [PrivacyPolicy, 'What information do you need to give in order to use this website?', :en,
   %q(we store the date and time they confirmed the candidate's permission.),
   %q(we store who the profile was created for (for example a parent, sibling or matchmaker).)],
  [PrivacyPolicy, 'What information do you need to give in order to use this website?', :bn,
   %q(পাত্র/পাত্রীর অনুমতি নিশ্চিত করার তারিখ ও সময় আমরা সংরক্ষণ করি।),
   %q(প্রোফাইলটি কার জন্য খোলা হয়েছে (যেমন মা-বাবা, ভাই/বোন বা ঘটক) তা আমরা সংরক্ষণ করি।)],

  # ---------------- Terms of Use ----------------
  [TermsOfUse, 'Profile Creation', :en,
   %q(When registering for someone else, you must tick the box confirming their permission, that the details are true and that they are of legal marriage age (21 for men, 18 for women). We keep a record of when you confirmed.),
   %q(By registering for someone else, you confirm that you have their permission, that the details are true and that they are of legal marriage age (21 for men, 18 for women).)],
  [TermsOfUse, 'Profile Creation', :bn,
   %q(অন্য কারো জন্য নিবন্ধনের সময় টিক দিয়ে নিশ্চিত করতে হবে যে তাঁর অনুমতি আছে, তথ্য সত্য এবং তাঁর বয়স বিয়ের আইনগত বয়সের সমান বা বেশি (ছেলেদের ২১, মেয়েদের ১৮)। আপনি কখন নিশ্চিত করেছেন, তার রেকর্ড আমরা রাখি।),
   %q(অন্য কারো জন্য নিবন্ধন করে আপনি নিশ্চিত করছেন যে তাঁর অনুমতি আছে, তথ্য সত্য এবং তাঁর বয়স বিয়ের আইনগত বয়সের সমান বা বেশি (ছেলেদের ২১, মেয়েদের ১৮)।)],
  [TermsOfUse, 'Confidentiality', :en,
   %q(Your photos are only shown to a member after a 1st Kobul between you has been accepted,),
   %q(Members can see your main profile photo; your other photos are only shown to a member after a Kobul between you has been accepted,)],
  [TermsOfUse, 'Confidentiality', :bn,
   %q(আপনাদের মধ্যে ১ম কবুল গ্রহণ হওয়ার পরই শুধু সেই সদস্যকে আপনার ছবি দেখানো হয়,),
   %q(সদস্যরা আপনার প্রধান প্রোফাইল ছবি দেখতে পান; বাকি ছবিগুলো আপনাদের মধ্যে কবুল গ্রহণ হওয়ার পরই শুধু সেই সদস্যকে দেখানো হয়,)],
  [TermsOfUse, 'Kobuls', :en,
   %q(A 1st Kobul stays open),
   %q(A Kobul stays open)],
  [TermsOfUse, 'Kobuls', :en,
   %q(2nd Kobuls do not expire.),
   %q(When a Kobul is accepted, a private chat opens for both members. The 2nd Kobul (agreeing to take it forward) and the 3rd Kobul (the final yes to the marriage proposal) are personal decisions between the two members.)],
  [TermsOfUse, 'Kobuls', :bn,
   %q(১ম কবুল ওয়েবসাইটে),
   %q(কবুল ওয়েবসাইটে)],
  [TermsOfUse, 'Kobuls', :bn,
   %q(২য় কবুলের মেয়াদ শেষ হয় না।),
   %q(কবুল গ্রহণ হলে দুজন সদস্যের জন্য প্রাইভেট চ্যাট চালু হয়। ২য় কবুল (সম্পর্কটি এগিয়ে নেওয়ার সম্মতি) ও ৩য় কবুল (বিয়ের প্রস্তাবে চূড়ান্ত হ্যাঁ) দুজন সদস্যের ব্যক্তিগত সিদ্ধান্ত।)]
].freeze

apply = ENV['APPLY'] == '1'

def clean_title(t)
  CGI.unescapeHTML(t.to_s).sub(/\A\s*\d+(\.\d+)*\.?\s*/, '').squish
end

def find_record(model, title)
  matches = model.all.select { |r| clean_title(r['title']) == title }
  matches.size == 1 ? matches.first : matches.size
end

# Turns a sentence into a pattern that allows any spacing (incl. non-breaking spaces)
# and either straight or curly apostrophes/quotes, as the editor may have saved either.
def pattern_for(text)
  src = Regexp.escape(text)
  src = src.gsub('\\ ', '[\\s\\u00A0]+')
  src = src.gsub("'", "['’]").gsub('"', '["“”]')
  Regexp.new(src)
end

# Replace inside one text node of the HTML, so formatting around it is kept.
def replace_in_html(html, old, new)
  frag = Nokogiri::HTML::DocumentFragment.parse(html.to_s)
  re = pattern_for(old.strip.empty? ? old : old)
  node = frag.xpath('.//text()').find { |t| t.text =~ re }
  if node
    node.content = node.text.sub(re, new)
    return [frag.to_html, true]
  end
  # The sentence has bold/italic words inside it, so it is split into pieces:
  # use the smallest element that holds the whole sentence and rewrite its text
  # (that one line loses its bold words; everything else stays as it was).
  el = frag.xpath('.//*').select { |e| e.text =~ re }.min_by { |e| e.text.length }
  return [html, false] unless el
  el.content = el.text.sub(re, new)
  [frag.to_html, true]
end

records = {}
problems = []
OPS.each do |model, title, _lang, _old, _new|
  key = [model.name, title]
  next if records.key?(key)
  rec = find_record(model, title)
  if rec.is_a?(Integer)
    problems << "#{model.name} '#{title}': found #{rec} records with this title"
  else
    records[key] = rec
  end
end

working = {}
records.each { |key, rec| working[key] = { 'content' => rec['content'].to_s, 'content_bn' => rec['content_bn'].to_s } }

OPS.each_with_index do |(model, title, lang, old, new), i|
  key = [model.name, title]
  next unless working[key]
  field = lang == :bn ? 'content_bn' : 'content'
  updated, ok = replace_in_html(working[key][field], old, new)
  if ok
    working[key][field] = updated
    puts "OK       #{i + 1}. #{model.name} / #{title} (#{lang})"
  else
    problems << "#{i + 1}. #{model.name} / #{title} (#{lang}): sentence not found: #{old.strip[0, 60]}..."
    puts "MISSING  #{i + 1}. #{model.name} / #{title} (#{lang})"
  end
end

puts
if problems.any?
  puts "#{problems.size} problem(s) - nothing was saved:"
  problems.each { |p| puts "  - #{p}" }
  exit
end

unless apply
  puts "All #{OPS.size} sentences found. Nothing saved yet (check only)."
  puts 'To save, run the same command with APPLY=1 in front.'
  exit
end

backup = File.expand_path("~/kobul_pages_backup_#{Time.now.strftime('%Y%m%d_%H%M%S')}.json")
File.write(backup, JSON.pretty_generate(records.map { |(m, t), r|
  { model: m, id: r.id, title: t, content: r['content'], content_bn: r['content_bn'] }
}))
puts "Backup saved: #{backup}"

ActiveRecord::Base.transaction do
  records.each do |key, rec|
    rec.update_columns(content: working[key]['content'], content_bn: working[key]['content_bn'], updated_at: Time.current)
  end
end
Rails.cache.clear rescue nil
puts "DONE - #{records.size} sections updated (#{OPS.size} sentences)."
