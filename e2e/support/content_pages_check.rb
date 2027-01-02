# Test for script/content_audit_pages_update.rb: makes test pages worded like the live
# ones, runs the script twice with APPLY=1 and prints what came out. The last line is
# "RESULT ok" or "RESULT fail: <reasons>". The test pages are kept for the browser test.
require 'stringio'

Faq.where("title LIKE 'E2E CA %'").destroy_all
TermsOfUse.where("title LIKE 'E2E CA %'").destroy_all
PrivacyPolicy.where("title LIKE 'E2E CA %'").destroy_all

faq = Faq.create!(title: 'E2E CA Kobuls', title_bn: 'E2E CA কবুল', display_order: 950,
  content: '<p><strong>How long does a Kobul wait for an answer?</strong></p><p>A Kobul stays open for a set number of days (currently 7). The receiver gets a reminder 2 days before it ends.</p>' \
           '<p><strong>Can anyone message me?</strong></p><p>No. Chat only opens after a Kobul between you has been accepted. Strangers can’t message you.</p>' \
           '<p>You can pay through our AamarPay payment gateway.</p>',
  content_bn: '<p><strong>আমার কবুল প্রত্যাখ্যাত হলে কী হয়?</strong></p><p>চ্যাট খোলে না, আর আপনার প্রজাপতি ফেরত আসে। আপনি অন্য ম্যাচ খোঁজা চালিয়ে যেতে পারেন।</p>' \
              '<p><strong>যে কেউ কি আমাকে মেসেজ করতে পারে?</strong></p><p>না। অপরিচিত কেউ আপনাকে মেসেজ করতে পারে না।</p>')
bkplus = Faq.create!(title: 'E2E CA BK+', display_order: 951,
  content: '<p><strong>What is BK+?</strong> BK+ is an optional paid membership.</p><p><strong>Does BK+ renew automatically?</strong> No. You are never charged without a new payment.</p>',
  content_bn: '<p><strong>BK+ কী?</strong> BK+ একটি ঐচ্ছিক পেইড মেম্বারশিপ। বোনাস বাটারফ্লাই পাবেন।</p>')
terms = TermsOfUse.create!(title: 'E2E CA 2.7 Kobuls', title_bn: 'E2E CA ২.৭ কবুল', display_order: 950,
  content: '<p>A Kobul stays open for the number of days shown on the website. If it is not answered by then, it closes and the sender gets the butterflies back.</p><p>Read our Privacy Statement.</p>',
  content_bn: '<p>2.2.1 ক্যান্ডিডেটের সম্মতি</p><p>এর মধ্যে উত্তর না এলে এটি বন্ধ হয়ে যায় এবং প্রেরক বাটারফ্লাই ফেরত পান।</p>')
bn_numbered = TermsOfUse.create!(title: 'E2E CA 3.7 BK+ Membership', title_bn: '৩.৭ E2E CA BK+ মেম্বারশিপ', display_order: 951,
  content: '<p>BK+ is optional.</p>', content_bn: '<p>BK+ ঐচ্ছিক।</p>')
privacy = PrivacyPolicy.create!(title: 'E2E CA 7 Notifications', display_order: 950,
  content: '<p>You can turn notifications off. When a device stops accepting notifications, we delete its address.</p>',
  content_bn: '<p>কোনো ডিভাইস নোটিফিকেশন নেওয়া বন্ধ করলে আমরা তার ঠিকানা মুছে ফেলি।</p>')

unblock = Faq.create!(title: 'E2E CA Block', display_order: 952,
  content: '<p>Log in and go to <strong>Privacy Settings → Block List</strong>, then tap "Unblock" next to the profile.</p><p>Keep this line.</p>')

def run_script(file = 'script/content_audit_pages_update.rb')
  ENV['APPLY'] = '1'
  old = $stdout
  $stdout = StringIO.new
  load Rails.root.join(file).to_s
  $stdout.string
ensure
  $stdout = old
end

first = run_script
second = run_script
third = run_script('script/content_audit_pages_update2.rb')
fourth = run_script('script/content_audit_pages_update2.rb')
unblock.reload
[faq, bkplus, terms, bn_numbered, privacy].each(&:reload)

fails = []
check = ->(ok, why) { fails << why unless ok }
check.(faq.content.include?('(currently 15)'), 'Kobul days not 15')
check.(faq.content.include?('aamarPay') && !faq.content.include?('AamarPay'), 'aamarPay not renamed')
check.(faq.content.scan('Can I share a profile with my family?').size == 1, 'share question not added once (EN)')
check.(faq.content_bn.include?('প্রজাপতিটি খরচ হয়ে যায়'), 'declined Kobul (BN) not fixed')
check.(faq.content_bn.scan('পরিবারের সঙ্গে কোনো প্রোফাইল শেয়ার করা যায়?').size == 1, 'share question not added once (BN)')
check.(bkplus.content.include?('<p><strong>What is BK+?</strong></p>'), 'BK+ question not on its own line')
check.(bkplus.content.include?('<p>BK+ is an optional paid membership.</p>'), 'BK+ answer not its own paragraph')
check.(bkplus.content_bn.include?('বোনাস প্রজাপতি') && !bkplus.content_bn.include?('বাটারফ্লাই'), 'বাটারফ্লাই not renamed')
check.(terms.content.scan('If the receiver declines it').size == 1, 'Terms Kobul sentence not added once')
check.(terms.content.include?('Privacy Policy'), 'Privacy Statement not renamed')
check.(terms.content_bn.include?('২.২.১ ক্যান্ডিডেটের'), 'Bangla sub-section number not in Bangla digits')
check.(terms.content_bn.scan('প্রাপক প্রত্যাখ্যান করলে').size == 1, 'Terms Kobul sentence (BN) not added once')
check.(privacy.content.scan('Shared mini biodata').size == 1, 'privacy mini biodata paragraph not added once')
check.(privacy.content_bn.scan('শেয়ার করা মিনি বায়োডাটা').size == 1, 'privacy mini biodata paragraph (BN) not added once')
check.(first.include?('Backup saved:'), 'no backup on first run')
check.(second.include?('0 section(s) would change'), "second run changed things again: #{second.lines.grep(/CHANGE|ADD|LAYOUT/).first(3).join(' | ')}")

check.(unblock.content.include?('open Blocked Profiles from the menu') && !unblock.content.include?('Block List'), 'unblock paragraph not rewritten')
check.(unblock.content.include?('<p>Keep this line.</p>'), 'other paragraph touched')
check.(third.include?('Done:') && fourth.include?('Nothing to change.'), 'second script not done once')
puts first.lines.grep(/section\(s\)|Backup/).join
puts "RESULT #{fails.empty? ? 'ok' : "fail: #{fails.join('; ')}"}"
