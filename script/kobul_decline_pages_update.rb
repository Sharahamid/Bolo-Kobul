# Updates the Admin-written pages (FAQ, Terms of Use, Privacy Policy, Precautionary
# Measures, About) to the Kobul rules decided on 1 Jan 2027:
#   - a Kobul stays open for 15 days (was 7)
#   - if it is declined, the butterfly counts as used (no return)
#   - it still comes back if the sender cancels or the Kobul expires unanswered
#
#   Check only (changes nothing, lists every change it would make):
#     RAILS_ENV=production bundle exec rails runner script/kobul_decline_pages_update.rb
#   Apply (saves a backup file in your home folder first):
#     APPLY=1 RAILS_ENV=production bundle exec rails runner script/kobul_decline_pages_update.rb
#
# At the end it lists any other sentence that still mentions a refund on decline or
# 7 days, so it can be worded by hand. Those are never changed automatically.

require 'json'

Q = %q(["“”]) # either straight or curly quotes, as the editor may have saved either
S = '[\s\u00A0]+' # any spacing, incl. non-breaking spaces

RULES = [
  # Days a Kobul stays open
  [/\((now|currently)#{S}7#{S}days\)/i, '(\1 15 days)'],
  [/\(এখন#{S}৭#{S}দিন\)/, '(এখন ১৫ দিন)'],
  [/open#{S}for#{S}7#{S}days/i, 'open for 15 days'],
  [/৭#{S}দিন#{S}খোলা/, '১৫ দিন খোলা'],
  # Declined Kobul: used, not returned (sentences written in the earlier update)
  [/Chat#{S}does#{S}not#{S}open,#{S}and#{S}your#{S}butterfly#{S}comes#{S}back\./,
   'Chat does not open, and the butterfly counts as used (it is not returned).'],
  [/#{Q}প্রত্যাখ্যান#{Q}#{S}চাপুন,#{S}প্রেরক#{S}বাটারফ্লাই#{S}ফেরত#{S}পাবেন।/,
   '“প্রত্যাখ্যান” চাপুন; প্রেরকের বাটারফ্লাই খরচ হয়ে যায়, ফেরত যায় না।'],
  [/#{Q}প্রত্যাখ্যান#{Q}#{S}চাপুন।#{S}১ম#{S}কবুলের#{S}ক্ষেত্রে#{S}প্রেরক#{S}বাটারফ্লাই#{S}ফেরত#{S}পান।/,
   '“প্রত্যাখ্যান” চাপুন; প্রেরকের বাটারফ্লাই খরচ হয়ে যায়, ফেরত যায় না।'],
  [/Tap#{S}Reject,#{S}and#{S}the#{S}sender#{S}gets#{S}their#{S}butterflies#{S}back\./,
   "Tap Reject. The Kobul ends there, and the sender's butterfly counts as used (it is not returned)."],
  [/Your#{S}butterfly#{S}is#{S}held#{S}while#{S}you#{S}wait#{S}for#{S}a#{S}reply,#{S}and#{S}it#{S}comes#{S}back#{S}if#{S}they#{S}decline#{S}or#{S}you#{S}cancel\./,
   'Your butterfly is held while you wait for a reply. It comes back if you cancel or the Kobul expires unanswered, but not if they decline.'],
  [/উত্তরের#{S}অপেক্ষায়#{S}থাকার#{S}সময়#{S}প্রজাপতি#{S}আটকে#{S}থাকে,#{S}আর#{S}প্রত্যাখ্যান#{S}বা#{S}বাতিল#{S}হলে#{S}ফেরত#{S}আসে।/,
   'উত্তরের অপেক্ষায় থাকার সময় প্রজাপতি আটকে থাকে। বাতিল করলে বা উত্তর ছাড়াই মেয়াদ শেষ হলে ফেরত আসে, তবে প্রত্যাখ্যান হলে নয়।']
].freeze

# Sentences already worded the new way are not listed again
DONE_WORDING = /not returned|not if they decline|counts as used|ফেরত যায় না|প্রত্যাখ্যান হলে নয়/

# Sentences that may still need hand wording after the rules above
LOOK = [
  /(declin|reject|not accept)[^.?!]*(return|back|refund)/i,
  /(return|back|refund)[^.?!]*(declin|reject)/i,
  /প্রত্যাখ্যান[^।?]*ফেরত/,
  /ফেরত[^।?]*প্রত্যাখ্যান/,
  /\b7#{S}days\b/i,
  /৭#{S}দিন/
].freeze

MODELS = [Faq, TermsOfUse, PrivacyPolicy, PrecautionaryMeasure, About].freeze
apply = ENV['APPLY'] == '1'

def rewrite(html)
  frag = Nokogiri::HTML::DocumentFragment.parse(html.to_s)
  changes = []
  frag.xpath('.//text()').each do |node|
    text = node.text
    new_text = RULES.reduce(text) { |t, (re, rep)| t.gsub(re, rep) }
    next if new_text == text
    changes << [text.squish, new_text.squish]
    node.content = new_text
  end
  [changes.any? ? frag.to_html : html.to_s, changes]
end

def sentences_to_look_at(html)
  text = Nokogiri::HTML::DocumentFragment.parse(html.to_s).text.gsub(/[\s\u00A0]+/, ' ')
  text.split(/(?<=[.?!।])\s+/).select { |s| s !~ DONE_WORDING && LOOK.any? { |re| s =~ re } }
end

updates = []
look = []
MODELS.each do |model|
  model.find_each do |rec|
    %w[content content_bn].each do |field|
      next unless rec.has_attribute?(field)
      new_html, changes = rewrite(rec[field])
      title = CGI.unescapeHTML(rec['title'].to_s).squish
      lang = field == 'content_bn' ? 'Bangla' : 'English'
      if changes.any?
        updates << [rec, field, new_html]
        changes.each do |old, new|
          puts "CHANGE   #{model.name} / #{title} (#{lang})"
          puts "   was:  #{old[0, 300]}"
          puts "   now:  #{new[0, 300]}"
        end
      end
      sentences_to_look_at(new_html).each { |s| look << "#{model.name} / #{title} (#{lang}): #{s[0, 300]}" }
    end
  end
end

puts
puts "#{updates.size} section text(s) would change."
if look.any?
  puts
  puts "STILL TO WORD BY HAND (not changed - send these lines to Claude):"
  look.uniq.each { |l| puts "  - #{l}" }
end

unless apply
  puts
  puts 'Nothing saved yet (check only). To save, run the same command with APPLY=1 in front.'
  exit
end
if updates.empty?
  puts 'Nothing to save.'
  exit
end

backup = File.expand_path("~/kobul_decline_pages_backup_#{Time.now.strftime('%Y%m%d_%H%M%S')}.json")
File.write(backup, JSON.pretty_generate(updates.map { |rec, field, _|
  { model: rec.class.name, id: rec.id, field: field, before: rec[field] }
}))
puts "Backup saved: #{backup}"

ActiveRecord::Base.transaction do
  updates.each { |rec, field, html| rec.update_columns(field => html, updated_at: Time.current) }
end
Rails.cache.clear rescue nil
puts "DONE - #{updates.size} section text(s) updated."
