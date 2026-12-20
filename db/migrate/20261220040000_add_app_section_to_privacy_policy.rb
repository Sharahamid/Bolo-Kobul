# Privacy Policy: adds the "Bolo Kobul app" section (needed for the Google Play
# review) and a few small additions to existing sections. Safe to run more than
# once: nothing is added twice, and sections edited by hand in admin are left as
# they are apart from the added sentences.
class AddAppSectionToPrivacyPolicy < ActiveRecord::Migration[8.1]
  class Policy < ApplicationRecord
    self.table_name = 'privacy_policies'
  end

  APP_TITLE = 'The Bolo Kobul app'

  APP_EN = <<~HTML
    <p>This policy applies to the Bolo Kobul website (bolokobul.com) and to the Bolo Kobul app for Android (package name com.bolokobul.app). Whenever this policy says "our website", it also means the app.</p>
    <p><strong>Who can use Bolo Kobul</strong><br>Bolo Kobul is for adults only. You must be 18 or older to create an account, and every person a profile is created for must also be 18 or older. We remove any account we find that belongs to, or was created for, someone under 18. Read our <a href="/child-safety">Child Safety Standards</a>.</p>
    <p><strong>Information we collect</strong></p>
    <ul>
      <li><strong>Account details:</strong> your name, email address, phone number and password. Your password is stored only in scrambled (encrypted) form, so nobody at Bolo Kobul can read it.</li>
      <li><strong>Profile details:</strong> date of birth, gender, religion, education, occupation, family details, location (city or district) and anything else you add to your marriage profile or biodata.</li>
      <li><strong>Photos and documents:</strong> profile photos and biodata files you upload.</li>
      <li><strong>Identity details:</strong> your NID or passport number, and, if you choose to get verified, a photo of your NID or passport and any supporting document you upload. Our verification team uses them only to confirm identity and age. They are never shown to other members.</li>
      <li><strong>Messages and activity:</strong> chats, Kobul requests and connections, favorites, profile visits, and reports you send.</li>
      <li><strong>Payments:</strong> if you buy a package or service, the amount, date and order number. Payments are made on the secure pages of our payment partner AamarPay (card, bKash, Nagad and other methods). We never see or store your card number or mobile banking PIN.</li>
      <li><strong>Device and usage information:</strong> your IP address, device type, operating system, browser and the pages you visit. We use it to keep accounts safe, fix problems and understand, in summary form, how Bolo Kobul is used.</li>
    </ul>
    <p><strong>App permissions</strong></p>
    <ul>
      <li><strong>Notifications:</strong> the app asks before sending notifications about new messages, Kobul requests and account updates. You can turn them off at any time in your phone's settings.</li>
      <li><strong>Photos and files:</strong> the app does not access your photos or camera on its own. When you choose to upload a photo or document, your phone's own picker opens, and only the file you choose is sent.</li>
    </ul>
    <p>The app does not read your contacts, call logs or SMS, and it does not track your location.</p>
    <p><strong>Signing in with Google or Facebook</strong><br>If you choose to sign in with Google or Facebook, we receive your name, email address and profile picture from that service, and we use them only to create your account and sign you in. We never receive your Google or Facebook password.</p>
    <p><strong>Services that help us run Bolo Kobul</strong></p>
    <ul>
      <li>Amazon Web Services: hosts our website, app and data.</li>
      <li>Google: Google Sign-In, Google Analytics (how the site and app are used, in summary form) and delivering notifications to Android phones.</li>
      <li>Facebook: Facebook Login.</li>
      <li>AamarPay: payments.</li>
      <li>Our SMS and email providers: verification codes, alerts and account emails.</li>
    </ul>
    <p>Each provider uses your information only to provide its service to us, under its own privacy policy. We do not sell your personal information, and we do not share it with advertisers.</p>
    <p><strong>How your information is protected</strong><br>All information sent between your device and our servers is encrypted (HTTPS). Identity documents can be seen only by our verification team.</p>
    <p><strong>Deleting your account</strong><br>You can delete your account and its data at any time, in the app or on the website: open the menu and go to Privacy Settings → Account Settings → Delete Account. Your account is hidden from other members straight away and erased permanently after 30 days. If you can't log in, email support@bolokobul.com from your registered email address with the subject "Delete my account". <a href="/delete-account">Full details</a>.</p>
  HTML

  APP_TITLE_BN = 'বলো কবুল অ্যাপ'

  APP_BN = <<~HTML
    <p>এই নীতি বলো কবুল ওয়েবসাইট (bolokobul.com) এবং অ্যান্ড্রয়েডের জন্য বলো কবুল অ্যাপ (প্যাকেজ নাম com.bolokobul.app) — দুটোর ক্ষেত্রেই প্রযোজ্য। এই নীতিতে যেখানে "আমাদের ওয়েবসাইট" বলা হয়েছে, সেখানে অ্যাপও বোঝানো হয়েছে।</p>
    <p><strong>কারা বলো কবুল ব্যবহার করতে পারবেন</strong><br>বলো কবুল শুধু প্রাপ্তবয়স্কদের জন্য। অ্যাকাউন্ট খুলতে আপনার বয়স কমপক্ষে ১৮ বছর হতে হবে, এবং যার জন্য প্রোফাইল তৈরি করা হচ্ছে তারও বয়স কমপক্ষে ১৮ বছর হতে হবে। ১৮ বছরের কম বয়সী কারও অ্যাকাউন্ট বা কারও জন্য তৈরি অ্যাকাউন্ট পেলে আমরা তা সরিয়ে ফেলি। আমাদের <a href="/child-safety">শিশু সুরক্ষা নীতি</a> পড়ুন।</p>
    <p><strong>আমরা যে তথ্য সংগ্রহ করি</strong></p>
    <ul>
      <li><strong>অ্যাকাউন্টের তথ্য:</strong> আপনার নাম, ইমেইল, ফোন নম্বর ও পাসওয়ার্ড। পাসওয়ার্ড শুধু এনক্রিপ্ট করা অবস্থায় রাখা হয়, তাই বলো কবুলের কেউ তা পড়তে পারে না।</li>
      <li><strong>প্রোফাইলের তথ্য:</strong> জন্মতারিখ, লিঙ্গ, ধর্ম, শিক্ষা, পেশা, পারিবারিক তথ্য, অবস্থান (শহর বা জেলা) এবং বিয়ের প্রোফাইল বা বায়োডাটায় আপনি যা যোগ করেন।</li>
      <li><strong>ছবি ও ডকুমেন্ট:</strong> আপনার আপলোড করা প্রোফাইল ছবি ও বায়োডাটা ফাইল।</li>
      <li><strong>পরিচয়ের তথ্য:</strong> আপনার এনআইডি বা পাসপোর্ট নম্বর, এবং আপনি ভেরিফাই করতে চাইলে এনআইডি বা পাসপোর্টের ছবি ও সহায়ক ডকুমেন্ট। আমাদের ভেরিফিকেশন টিম শুধু পরিচয় ও বয়স নিশ্চিত করতে এগুলো ব্যবহার করে। অন্য সদস্যদের কখনো দেখানো হয় না।</li>
      <li><strong>মেসেজ ও কার্যকলাপ:</strong> চ্যাট, কবুল অনুরোধ ও সংযোগ, পছন্দের তালিকা, প্রোফাইল ভিজিট এবং আপনার পাঠানো রিপোর্ট।</li>
      <li><strong>পেমেন্ট:</strong> কোনো প্যাকেজ বা সেবা কিনলে টাকার পরিমাণ, তারিখ ও অর্ডার নম্বর। পেমেন্ট হয় আমাদের পেমেন্ট পার্টনার আমারপে-র নিরাপদ পেজে (কার্ড, বিকাশ, নগদ ও অন্যান্য মাধ্যম)। আমরা কখনো আপনার কার্ড নম্বর বা মোবাইল ব্যাংকিং পিন দেখি না বা রাখি না।</li>
      <li><strong>ডিভাইস ও ব্যবহারের তথ্য:</strong> আপনার আইপি ঠিকানা, ডিভাইসের ধরন, অপারেটিং সিস্টেম, ব্রাউজার এবং যে পেজগুলো দেখেন। অ্যাকাউন্ট নিরাপদ রাখতে, সমস্যা ঠিক করতে এবং সামগ্রিকভাবে বলো কবুল কীভাবে ব্যবহৃত হয় তা বুঝতে আমরা এটি ব্যবহার করি।</li>
    </ul>
    <p><strong>অ্যাপের অনুমতি</strong></p>
    <ul>
      <li><strong>নোটিফিকেশন:</strong> নতুন মেসেজ, কবুল অনুরোধ ও অ্যাকাউন্টের খবর জানাতে অ্যাপ আগে আপনার অনুমতি চায়। ফোনের সেটিংসে যেকোনো সময় এটি বন্ধ করতে পারেন।</li>
      <li><strong>ছবি ও ফাইল:</strong> অ্যাপ নিজে থেকে আপনার ছবি বা ক্যামেরা ব্যবহার করে না। আপনি কোনো ছবি বা ডকুমেন্ট আপলোড করতে চাইলে ফোনের নিজস্ব পিকার খোলে, এবং শুধু আপনার বেছে নেওয়া ফাইলটিই পাঠানো হয়।</li>
    </ul>
    <p>অ্যাপ আপনার কন্টাক্ট, কল লগ বা এসএমএস পড়ে না, এবং আপনার অবস্থান ট্র্যাক করে না।</p>
    <p><strong>গুগল বা ফেসবুক দিয়ে সাইন ইন</strong><br>গুগল বা ফেসবুক দিয়ে সাইন ইন করলে আমরা সেখান থেকে আপনার নাম, ইমেইল ও প্রোফাইল ছবি পাই, এবং শুধু অ্যাকাউন্ট তৈরি ও সাইন ইনের জন্য তা ব্যবহার করি। আমরা কখনো আপনার গুগল বা ফেসবুকের পাসওয়ার্ড পাই না।</p>
    <p><strong>যেসব সেবা বলো কবুল চালাতে সাহায্য করে</strong></p>
    <ul>
      <li>অ্যামাজন ওয়েব সার্ভিসেস: আমাদের ওয়েবসাইট, অ্যাপ ও তথ্য হোস্ট করে।</li>
      <li>গুগল: গুগল সাইন-ইন, গুগল অ্যানালিটিক্স (সাইট ও অ্যাপ সামগ্রিকভাবে কীভাবে ব্যবহৃত হয়) এবং অ্যান্ড্রয়েড ফোনে নোটিফিকেশন পৌঁছানো।</li>
      <li>ফেসবুক: ফেসবুক লগইন।</li>
      <li>আমারপে: পেমেন্ট।</li>
      <li>আমাদের এসএমএস ও ইমেইল সেবাদাতা: ভেরিফিকেশন কোড, সতর্কবার্তা ও অ্যাকাউন্টের ইমেইল।</li>
    </ul>
    <p>প্রতিটি সেবাদাতা শুধু আমাদের সেবা দিতে, নিজস্ব গোপনীয়তা নীতি অনুযায়ী আপনার তথ্য ব্যবহার করে। আমরা আপনার ব্যক্তিগত তথ্য বিক্রি করি না এবং বিজ্ঞাপনদাতাদের সঙ্গে শেয়ার করি না।</p>
    <p><strong>আপনার তথ্য যেভাবে সুরক্ষিত থাকে</strong><br>আপনার ডিভাইস ও আমাদের সার্ভারের মধ্যে পাঠানো সব তথ্য এনক্রিপ্ট করা থাকে (HTTPS)। পরিচয়ের ডকুমেন্ট শুধু আমাদের ভেরিফিকেশন টিম দেখতে পারে।</p>
    <p><strong>অ্যাকাউন্ট মুছে ফেলা</strong><br>অ্যাপ বা ওয়েবসাইট থেকে যেকোনো সময় আপনার অ্যাকাউন্ট ও তথ্য মুছে ফেলতে পারেন: মেনু খুলে প্রাইভেসি সেটিংস → অ্যাকাউন্ট সেটিংস → ডিলিট অ্যাকাউন্ট-এ যান। অ্যাকাউন্টটি সঙ্গে সঙ্গে অন্য সদস্যদের কাছ থেকে লুকিয়ে যায় এবং ৩০ দিন পর স্থায়ীভাবে মুছে যায়। লগইন করতে না পারলে আপনার নিবন্ধিত ইমেইল থেকে support@bolokobul.com-এ "Delete my account" বিষয় লিখে ইমেইল করুন। <a href="/delete-account">বিস্তারিত</a>।</p>
  HTML

  BN_DIGITS = '০১২৩৪৫৬৭৮৯'

  def up
    add_app_section
    add_to(/What information do you need/i,
           en_mark: '18 or older', en: '<p>You must be 18 or older to use Bolo Kobul.</p>',
           bn_mark: '১৮ বছর', bn: '<p>বলো কবুল ব্যবহার করতে আপনার বয়স কমপক্ষে ১৮ বছর হতে হবে।</p>',
           at_start: true)
    add_to(/How does the website use/i,
           en_mark: '/delete-account',
           en: '<p>You can also delete your account yourself at any time. See <a href="/delete-account">bolokobul.com/delete-account</a>.</p>',
           bn_mark: '/delete-account',
           bn: '<p>আপনি নিজেও যেকোনো সময় আপনার অ্যাকাউন্ট মুছে ফেলতে পারেন। দেখুন <a href="/delete-account">bolokobul.com/delete-account</a>।</p>')
    add_to(/Linking to Third.party/i,
           en_mark: 'Amazon Web Services',
           en: '<p>We also use Google (Google Sign-In and Google Analytics) and Amazon Web Services, which hosts our website and app. The full list is in the section "The Bolo Kobul app".</p>',
           bn_mark: 'অ্যামাজন',
           bn: '<p>আমরা গুগল (গুগল সাইন-ইন ও গুগল অ্যানালিটিক্স) এবং আমাদের ওয়েবসাইট ও অ্যাপ হোস্ট করা অ্যামাজন ওয়েব সার্ভিসেসও ব্যবহার করি। পুরো তালিকা "বলো কবুল অ্যাপ" অংশে আছে।</p>')
  end

  def down
    # Nothing to undo automatically: the text can be edited or removed in admin.
  end

  private

  def add_app_section
    return if Policy.where('title ILIKE ?', "%#{APP_TITLE}%").exists?

    policies = Policy.order(:display_order, :id).to_a
    before = policies.find { |p| p.title.to_s =~ /Questions or Comments/i }

    if before
      position = policies.index(before)
      number_en = before.title[/\A\s*(\d+)/, 1]
      number_bn = before.title_bn.to_s[/\A\s*([#{BN_DIGITS}]+)/, 1]
      # Keep every section in a clean order, with the new one just before "Questions or Comments"
      policies.insert(position, :new)
      policies.each_with_index { |p, i| p.update_columns(display_order: i + 1) unless p == :new }
      order = position + 1
      if number_en
        before.update_columns(title: before.title.sub(/\A(\s*)\d+/) { "#{$1}#{number_en.to_i + 1}" })
      end
      if number_bn
        next_bn = bn_number(number_bn) + 1
        before.update_columns(title_bn: before.title_bn.sub(/\A(\s*)[#{BN_DIGITS}]+/) { "#{$1}#{to_bn(next_bn)}" })
      end
      title = number_en ? "#{number_en}. #{APP_TITLE}" : APP_TITLE
      title_bn = number_bn ? "#{number_bn}. #{APP_TITLE_BN}" : (number_en ? "#{to_bn(number_en.to_i)}. #{APP_TITLE_BN}" : APP_TITLE_BN)
    else
      order = policies.map(&:display_order).compact.max.to_i + 1
      title, title_bn = APP_TITLE, APP_TITLE_BN
    end

    Policy.create!(title: title, title_bn: title_bn, content: APP_EN, content_bn: APP_BN, display_order: order)
  end

  def add_to(title_pattern, en_mark:, en:, bn_mark:, bn:, at_start: false)
    policy = Policy.order(:display_order, :id).to_a.find { |p| p.title.to_s =~ title_pattern }
    return unless policy

    changes = {}
    unless policy.content.to_s.include?(en_mark)
      changes[:content] = at_start ? en + policy.content.to_s : policy.content.to_s + en
    end
    if policy.content_bn.present? && !policy.content_bn.include?(bn_mark)
      changes[:content_bn] = at_start ? bn + policy.content_bn : policy.content_bn + bn
    end
    policy.update_columns(changes.merge(updated_at: Time.current)) if changes.any?
  end

  def bn_number(str)
    str.chars.map { |c| BN_DIGITS.index(c) }.join.to_i
  end

  def to_bn(num)
    num.to_s.chars.map { |c| BN_DIGITS[c.to_i] }.join
  end
end
