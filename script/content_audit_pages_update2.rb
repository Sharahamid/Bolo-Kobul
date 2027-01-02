# Follow-up to content_audit_pages_update.rb: six answers whose sentences are split by
# bold text or links on the live pages, so they are rewritten as a whole paragraph.
#
#   Check only:  RAILS_ENV=production bundle exec rails runner script/content_audit_pages_update2.rb
#   Apply:       APPLY=1 RAILS_ENV=production bundle exec rails runner script/content_audit_pages_update2.rb

require 'json'

# [name, the paragraph contains this, new paragraph text]
FIXES = [
  ['Unblock path (EN)', /Privacy Settings\s*→\s*Block List/,
   'Log in and open Blocked Profiles from the menu (or Privacy Settings → Blocked & hidden profiles), then tap “Unblock” next to the profile. Only the member who blocked can unblock.'],
  ['Unblock path (BN)', /ব্লক তালিকা/,
   'লগইন করে মেনু থেকে “ব্লক করা প্রোফাইল” খুলুন (অথবা গোপনীয়তা সেটিংস → ব্লক ও লুকানো প্রোফাইল), তারপর প্রোফাইলের পাশে “আনব্লক” চাপুন। শুধু যিনি ব্লক করেছেন, তিনিই আনব্লক করতে পারবেন।'],
  ['Card safety answer (EN)', /100% Secure/i,
   "Yes. You enter your card details on aamarPay's secure payment page, not on Bolo Kobul. The connection is encrypted (HTTPS), and Bolo Kobul never sees or stores your card number, PIN or password."],
  ['Error report intro (EN)', /We are sorry that you are facing an error/,
   'Sorry about that! Please report the error to our Customer Support with these details:'],
  ['Block how (EN)', /Use the Block button on their request or chat/,
   'Use “Report & Block” from the three-dot menu (⋮) on their profile or chat. You can see and unblock people later from Blocked Profiles in the menu.'],
  ['Block how (BN)', /ব্লক বোতাম ব্যবহার করুন/,
   'তাঁর প্রোফাইল বা চ্যাটের তিন-বিন্দু মেনু (⋮) থেকে “রিপোর্ট ও ব্লক” ব্যবহার করুন। পরে মেনুর “ব্লক করা প্রোফাইল” থেকে দেখতে ও আনব্লক করতে পারবেন।']
].freeze

apply = ENV['APPLY'] == '1'
found = Hash.new(0)
updates = []

Faq.find_each do |rec|
  %w[content content_bn].each do |field|
    html = rec[field].to_s
    next if html.blank?
    frag = Nokogiri::HTML::DocumentFragment.parse(html)
    changed = false
    frag.css('p, li').each do |block|
      next if block.css('p, li').any? # only the innermost paragraph
      text = block.text.gsub(/[\s\u00A0]+/, ' ').strip
      FIXES.each do |name, marker, new_text|
        next unless text.match?(marker)
        puts "CHANGE   Faq / #{rec.title} (#{field == 'content_bn' ? 'Bangla' : 'English'})"
        puts "   was:  #{text[0, 300]}"
        puts "   now:  #{new_text}"
        block.children.remove
        block.add_child(Nokogiri::XML::Text.new(new_text, frag.document))
        found[name] += 1
        changed = true
        break
      end
    end
    updates << [rec, field, frag.to_html] if changed
  end
end

missing = FIXES.map(&:first).reject { |n| found[n].positive? }
puts
puts "Not found (already corrected): #{missing.join(', ')}" if missing.any?
records = updates.map(&:first).uniq
puts "#{records.size} section(s) would change."

if records.empty?
  puts 'Nothing to change.'
elsif !apply
  puts 'Nothing was changed. To save, run the same command with APPLY=1 at the start.'
else
  backup = File.expand_path("~/content_audit_pages2_backup_#{Time.now.strftime('%Y%m%d_%H%M%S')}.json")
  File.write(backup, JSON.pretty_generate(records.map { |r| { id: r.id, content: r.content, content_bn: r.content_bn } }))
  puts "Backup saved: #{backup}"
  ActiveRecord::Base.transaction do
    updates.each { |rec, field, value| rec[field] = value }
    records.each { |r| r.save!(validate: false) }
  end
  puts "Done: #{records.size} section(s) updated."
end
