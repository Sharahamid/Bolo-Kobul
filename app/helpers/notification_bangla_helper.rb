# Notifications are saved in English. On Bangla pages the known sentences are shown in
# Bangla; links, profile IDs and names inside them stay as they are. Anything else
# (for example a message typed by the admin) is shown as written.
module NotificationBanglaHelper
  LINK = '(<a [^>]*>)'.freeze
  ID = '(\S+?)'.freeze

  NOTIFICATION_BANGLA = [
    [/\A#{ID} did not accept your Kobul! Keep exploring — the right match is out there!\z/,
     '\1 আপনার কবুল গ্রহণ করেননি। খুঁজতে থাকুন — সঠিক মানুষটি নিশ্চয়ই আছেন!'],
    [/\AA butterfly has fluttered your way! Someone is interested in getting to know you\. #{LINK}See Who<\/a>\z/,
     'একটি বাটারফ্লাই আপনার কাছে উড়ে এসেছে! কেউ একজন আপনাকে জানতে আগ্রহী। \1দেখুন কে</a>'],
    [/\AGood news! #{ID} has accepted your Kobul! You can chat now\. #{LINK}Check Their Profile<\/a>\z/,
     'সুখবর! \1 আপনার কবুল গ্রহণ করেছেন! এখন চ্যাট করতে পারবেন। \2প্রোফাইল দেখুন</a>'],
    [/\ASorry, #{ID} did not accept your Kobul! Do not give up — keep exploring!\z/,
     'দুঃখিত, \1 আপনার কবুল গ্রহণ করেননি। হাল ছাড়বেন না — খুঁজতে থাকুন!'],
    [/\AYou accepted a Kobul! #{LINK}View Their Profile<\/a>: #{ID}\. You can chat now\.\z/,
     'আপনি একটি কবুল গ্রহণ করেছেন! \1প্রোফাইল দেখুন</a>: \2। এখন চ্যাট করতে পারবেন।'],
    [/\AYou have a new message from #{ID}\. #{LINK}Read and Reply<\/a>\z/,
     '\1 আপনাকে নতুন বার্তা পাঠিয়েছেন। \2পড়ুন ও উত্তর দিন</a>'],
    [/\AYou have cancel{1,2}ed your Kobul request to #{ID}\. Your butterfly is on its way back!\z/,
     'আপনি \1-কে পাঠানো কবুলের অনুরোধ বাতিল করেছেন। আপনার বাটারফ্লাই ফেরত আসছে!'],
    [/\AYou have cancel{1,2}ed your Kobul to #{ID}\.\z/,
     'আপনি \1-কে পাঠানো কবুল বাতিল করেছেন।'],
    [/\AYou have declined #{ID}'s Kobul request\. Keep exploring other profiles\.\z/,
     'আপনি \1-এর কবুলের অনুরোধ প্রত্যাখ্যান করেছেন। অন্য প্রোফাইলগুলো দেখতে থাকুন।'],
    [/\AYou have received a butterfly from (.+) through a referral!\z/,
     'রেফারেলের মাধ্যমে \1-এর কাছ থেকে একটি বাটারফ্লাই পেয়েছেন!'],
    [/\AYou have run out of butterflies! Purchase more to continue exploring and connecting\. #{LINK}Get More Butterflies →<\/a>\z/,
     'আপনার বাটারফ্লাই শেষ! খোঁজা ও যোগাযোগ চালিয়ে যেতে আরও কিনুন। \1আরও বাটারফ্লাই নিন →</a>'],
    # Google Play app: the buying part is removed before this runs
    [/\AYou have run out of butterflies!\z/, 'আপনার বাটারফ্লাই শেষ!'],
    [/\AYou only have (\d+) butterfl(?:y|ies) left\. Get more to keep connecting with new profiles! #{LINK}Get More Butterflies →<\/a>\z/,
     'আপনার আর মাত্র \1টি বাটারফ্লাই বাকি। নতুন প্রোফাইলের সঙ্গে যোগাযোগ রাখতে আরও নিন! \2আরও বাটারফ্লাই নিন →</a>'],
    [/\AYou only have (\d+) butterfl(?:y|ies) left\.\z/, 'আপনার আর মাত্র \1টি বাটারফ্লাই বাকি।'],
    [/\AYour Kobul has been sent successfully\. We will notify you as soon as they respond\. #{LINK}View Profile<\/a>\z/,
     'আপনার কবুল পাঠানো হয়েছে। উত্তর এলেই আপনাকে জানানো হবে। \1প্রোফাইল দেখুন</a>'],
    [/\AYour purchase was successful! You have received (\d+) Butterfl(?:y|ies)\. Enjoy!\z/,
     'কেনাকাটা সফল হয়েছে! আপনি \1টি বাটারফ্লাই পেয়েছেন। উপভোগ করুন!'],
    [/\AYour purchase was successful! You have received (.+)\. Enjoy!\z/,
     'কেনাকাটা সফল হয়েছে! আপনি পেয়েছেন: \1। উপভোগ করুন!'],
    [/\AYour support request has been updated\. #{LINK}See details<\/a>\z/,
     'আপনার সহায়তার অনুরোধে নতুন আপডেট আছে। \1বিস্তারিত দেখুন</a>'],
    [/\AReminder: a Kobul you received expires in 2 days\. Accept or decline it before it closes\. #{LINK}See Who<\/a>\z/,
     'মনে করিয়ে দিচ্ছি: আপনার পাওয়া একটি কবুলের মেয়াদ ২ দিন পর শেষ হবে। বন্ধ হওয়ার আগে গ্রহণ বা প্রত্যাখ্যান করুন। \1দেখুন কে</a>'],
    # Added November 2026: the rest of the member notifications
    [/\AReminder: #{ID} sent you a 2nd Kobul (\d+) days ago and is waiting for your answer\. #{LINK}See Profile<\/a>\z/,
     'মনে করিয়ে দিচ্ছি: \\1 \\2 দিন আগে আপনাকে একটি ২য় কবুল পাঠিয়েছেন এবং আপনার উত্তরের অপেক্ষায় আছেন। \\3প্রোফাইল দেখুন</a>'],
    [/\AYou and #{ID} accepted a Kobul (\d+) days ago\. Send a 2nd Kobul to start chatting\. #{LINK}View Profile<\/a>\z/,
     'আপনি ও \\1 \\2 দিন আগে একটি কবুল গ্রহণ করেছেন। চ্যাট শুরু করতে একটি ২য় কবুল পাঠান। \\3প্রোফাইল দেখুন</a>'],
    [/\AYour 2nd Kobul has been sent to #{ID}\. We will notify you as soon as they respond\. #{LINK}View Profile<\/a>\z/,
     'আপনার ২য় কবুল \\1-কে পাঠানো হয়েছে। উত্তর এলেই আপনাকে জানানো হবে। \\2প্রোফাইল দেখুন</a>'],
    [/\AWelcome to Bolo Kobul! Your account is ready\. Complete your profile and partner preferences to see your best matches\. #{LINK}Get Started →<\/a>\z/,
     'বলো কবুলে স্বাগতম! আপনার অ্যাকাউন্ট তৈরি হয়েছে। সেরা মিলগুলো দেখতে আপনার প্রোফাইল ও পছন্দের তথ্য সম্পূর্ণ করুন। \\1শুরু করুন →</a>'],
    [/\A#{ID} would like to chat with you\. #{LINK}Check out their Profile<\/a> and begin chatting\z/,
     '\1 আপনার সঙ্গে চ্যাট করতে চান। \2তাঁর প্রোফাইল দেখুন</a> এবং চ্যাট শুরু করুন'],
    [/\A#{ID} has accepted your 2nd Kobul\. You can now #{LINK}Begin Chatting<\/a> safely! Best of [Ll]uck! (?:<3|💛)\z/,
     '\1 আপনার ২য় কবুল গ্রহণ করেছেন। এখন নিরাপদে \2চ্যাট শুরু করুন</a>! শুভকামনা! 💛'],
    [/\A#{LINK}Start Chatting<\/a> with #{ID}! Your name or number will still not be disclosed\.\z/,
     '\2-এর সঙ্গে \1চ্যাট শুরু করুন</a>! আপনার নাম বা নম্বর এখনো প্রকাশ করা হবে না।'],
    [/\AYou have a new message from #{ID}\. #{LINK}Read and Reply<\/a>\z/,
     '\1 আপনাকে নতুন বার্তা পাঠিয়েছেন। \2পড়ুন ও উত্তর দিন</a>'],
    [/\AYou have declined (\S+?)'s 2nd Kobul request\. Keep exploring other profiles\.\z/,
     'আপনি \1-এর ২য় কবুল প্রত্যাখ্যান করেছেন। অন্য প্রোফাইলগুলো দেখতে থাকুন।'],
    [/\AYou have cancel{1,2}ed your Kobul to #{ID}\.\z/,
     'আপনি \1-কে পাঠানো কবুল বাতিল করেছেন।'],
    [/\AYour (?:Kobul|Kobul 1 request) (?:has )?expired without a response\. Keep exploring — your soulmate is waiting!\z/,
     'উত্তর না পাওয়ায় আপনার কবুলের মেয়াদ শেষ হয়েছে। খুঁজতে থাকুন — আপনার জীবনসঙ্গী অপেক্ষা করছেন!'],
    [/\AYour profile is (\d+)% complete\. A complete profile gets (?:5x|much) more attention! #{LINK}Complete Profile<\/a>\z/,
     'আপনার প্রোফাইল \1% সম্পূর্ণ। সম্পূর্ণ প্রোফাইল অনেক বেশি মনোযোগ পায়! \2প্রোফাইল সম্পূর্ণ করুন</a>'],
    [/\AYour profile was viewed (\d+) times? this week! A complete profile attracts more attention\. #{LINK}Complete Profile<\/a>\z/,
     'এই সপ্তাহে আপনার প্রোফাইল \1 বার দেখা হয়েছে! সম্পূর্ণ প্রোফাইল আরও বেশি মনোযোগ পায়। \2প্রোফাইল সম্পূর্ণ করুন</a>'],
    [/\AYou have run out of butterflies! Purchase more to continue exploring and connecting\. #{LINK}Get More Butterflies →<\/a>\z/,
     'আপনার বাটারফ্লাই শেষ হয়ে গেছে! খোঁজা ও যোগাযোগ চালিয়ে যেতে আরও কিনুন। \1আরও বাটারফ্লাই নিন →</a>'],
    [/\AYou only have (\d+) butterfl(?:y|ies) left\. Get more to keep connecting with new profiles! #{LINK}Get More Butterflies →<\/a>\z/,
     'আপনার মাত্র \1টি বাটারফ্লাই বাকি আছে। নতুন প্রোফাইলের সঙ্গে যোগাযোগ চালিয়ে যেতে আরও নিন! \2আরও বাটারফ্লাই নিন →</a>'],
    [/\AYou have received a butterfly from (.+) through a referral!\z/,
     'রেফারেলের মাধ্যমে \1-এর কাছ থেকে আপনি একটি বাটারফ্লাই পেয়েছেন!'],
    # Daily friendly nudges (lib/tasks/nudges.rake)
    [/\ASomeone saved you to their favou?rites today 💛 #{LINK}See who<\/a>\z/,
     'আজ একজন আপনাকে ফেভারিটে রেখেছেন 💛 \\1কে, দেখুন</a>'],
    [/\A(\d+) members saved you to their favou?rites today 💛 #{LINK}See who<\/a>\z/,
     'আজ \\1 জন সদস্য আপনাকে ফেভারিটে রেখেছেন 💛 \\2কারা, দেখুন</a>'],
    [/\AA (\d+)% match just joined Bolo Kobul ✨ #{LINK}Take a look<\/a>\z/,
     '\\1% মিলের একজন সদস্য এইমাত্র বলো কবুলে যোগ দিয়েছেন ✨ \\2দেখে নিন</a>'],
    [/\A(\d+) new members? (?:match|matches) your preferences this week 💛 #{LINK}See them<\/a>\z/,
     'এই সপ্তাহে \\1 জন নতুন সদস্য আপনার পছন্দের সঙ্গে মিলে যান 💛 \\2দেখুন</a>'],
    [/\AThere is an update on your Ticket No\. # (\d+)\. #{LINK}Show details<\/a>\z/,
     'আপনার টিকিট নং #\1-এ নতুন আপডেট আছে। \2বিস্তারিত দেখুন</a>']
  ].freeze

  # "complete your profile" reminder that names one missing section
  SECTION_REMINDER = /\AYour profile is (\d+)% complete\. Next, add your (.+?) so families can get to know you better\. #{LINK}Add \2<\/a>\z/

  def bangla_notification(text)
    text = text.to_s.strip
    if (m = text.match(SECTION_REMINDER))
      en = I18n.t('dashboard.todo', locale: :en)
      key = en.is_a?(Hash) ? en.key(m[2]) : nil
      label = key ? I18n.t("dashboard.todo.#{key}", locale: :bn) : m[2]
      return "আপনার প্রোফাইল #{local_digits(m[1])}% সম্পূর্ণ। এবার আপনার #{label} যোগ করুন, যাতে পরিবারগুলো আপনাকে আরও ভালোভাবে জানতে পারে। #{m[3]}#{label} যোগ করুন</a>"
    end
    NOTIFICATION_BANGLA.each do |pattern, bangla|
      match = text.match(pattern)
      next unless match

      # Plain counts get Bangla digits; links, names and profile IDs stay as they are
      return bangla.gsub(/\\(\d)/) do
        value = match[Regexp.last_match(1).to_i]
        value.match?(/\A\d+\z/) ? local_digits(value) : value
      end
    end
    text
  end
end
