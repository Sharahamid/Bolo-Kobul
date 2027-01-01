# Updates the Admin-written pages (FAQ, Terms of Use, Privacy Policy, Precautionary
# Measures, About) to the privacy rule decided on 1 Jan 2027:
#   - other members see only the city and country, never the full address
#   - family members' names are never shown to other members (not even after a Kobul)
#   - a Kobul accepted opens the chat, the other photos and the company name
#
#   Check only (changes nothing, lists every change it would make):
#     RAILS_ENV=production bundle exec rails runner script/privacy_pages_update.rb
#   Apply (saves a backup file in your home folder first):
#     APPLY=1 RAILS_ENV=production bundle exec rails runner script/privacy_pages_update.rb
#
# At the end it lists any other sentence about family names or addresses, so it can be
# worded by hand. Those are never changed automatically.

require 'json'

S = '[\s\u00A0]+' # any spacing, incl. non-breaking spaces
A = %q(['’]) # straight or curly apostrophe

RULES = [
  [/and#{S}you#{S}can#{S}see#{S}each#{S}other#{A}s#{S}other#{S}photos#{S}and#{S}family#{S}members#{A}#{S}names\./,
   "and you can see each other's other photos and company name. Addresses and family members' names are never shown."],
  [/you#{S}can#{S}see#{S}each#{S}other#{A}s#{S}other#{S}photos,#{S}company#{S}name#{S}and#{S}family#{S}members#{A}#{S}names\./,
   "you can see each other's other photos and company name. Addresses and family members' names are never shown."],
  [/আর#{S}একে#{S}অপরের#{S}বাকি#{S}ছবি#{S}ও#{S}পরিবারের#{S}সদস্যদের#{S}নাম#{S}দেখতে#{S}পান।/,
   'আর একে অপরের বাকি ছবি ও প্রতিষ্ঠানের নাম দেখতে পান। ঠিকানা ও পরিবারের সদস্যদের নাম কখনো দেখানো হয় না।'],
  [/আর#{S}একে#{S}অপরের#{S}বাকি#{S}ছবি,#{S}প্রতিষ্ঠানের#{S}নাম#{S}ও#{S}পরিবারের#{S}সদস্যদের#{S}নাম#{S}দেখতে#{S}পান।/,
   'আর একে অপরের বাকি ছবি ও প্রতিষ্ঠানের নাম দেখতে পান। ঠিকানা ও পরিবারের সদস্যদের নাম কখনো দেখানো হয় না।'],
  # Search filters by present location (city), not by address
  [/পেশা#{S}ও#{S}বর্তমান#{S}ঠিকানার#{S}মতো/, 'পেশা ও বর্তমান অবস্থানের (শহর) মতো']
].freeze

# Sentences that may still need hand wording after the rules above
LOOK = [
  /family#{S}members?#{A}?#{S}names?|names#{S}of#{S}(parents|relatives|family)/i,
  /\baddress(es)?\b/i,
  /পরিবারের#{S}সদস্যদের#{S}নাম|আত্মীয়দের#{S}নাম|বাবা-মায়ের#{S}নাম/,
  /ঠিকানা/
].freeze

# Sentences already worded the new way are not listed again
DONE_WORDING = /never shown|কখনো দেখানো হয় না|e-?mail address|ই-?মেইল|@bolokobul\.com|IP\)? address|আইপি|notification address|নোটিফিকেশন ঠিকানা|ঠিকানা মুছে|its address|Iqbal Road|ইকবাল রোড|home address|বাসার ঠিকানা|আপনার ঠিকানা চা|Asks for your addres|internet address|তার ঠিকানা আমরা|mailing address|full addresses in it|বর্তমান অবস্থানের/i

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

backup = File.expand_path("~/privacy_pages_backup_#{Time.now.strftime('%Y%m%d_%H%M%S')}.json")
File.write(backup, JSON.pretty_generate(updates.map { |rec, field, _|
  { model: rec.class.name, id: rec.id, field: field, before: rec[field] }
}))
puts "Backup saved: #{backup}"

ActiveRecord::Base.transaction do
  updates.each { |rec, field, html| rec.update_columns(field => html, updated_at: Time.current) }
end
Rails.cache.clear rescue nil
puts "DONE - #{updates.size} section text(s) updated."
