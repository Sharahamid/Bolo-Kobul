# Creates made-up members for the browser tests. LOCAL / TEST DATABASES ONLY.
# Usage: bin/rails runner e2e/support/seed.rb
abort('Refusing to seed test members into production') if Rails.env.production?

PASSWORD = 'Test1234pass!'.freeze
FIXTURES = Rails.root.join('e2e', 'fixtures')

# Start clean: remove previous test members (all use @example.com addresses)
User.where("email LIKE '%@example.com'").find_each(&:destroy)

def member(key, name:, gender:, phone:, nid:)
  user = User.new(
    name: name, email: "#{key}@example.com", phone_number: phone, created_for: :self,
    password: PASSWORD, password_confirmation: PASSWORD
  )
  user.verified = true
  user.save!
  user.update_columns(butterfly_number: 50)

  profile = user.marriage_profiles.new(
    name: name, gender: gender, date_of_birth: Date.new(1995, 5, 20), religion: :islam,
    marital_status: :unmarried, height_ft: '5', height_inch: '6', highest_education_level: :graduate,
    blood_group: 'B+', hometown: 'Dhaka', present_location: 'Dhaka', nid_or_passport: nid,
    about_my_self: "Test profile for automated checks (#{key})."
  )
  profile.identification_document = File.open(FIXTURES.join('test-id-card.png'))
  profile.save!

  profile.create_partner_preference!(religion: :islam, gender: gender.to_s == 'male' ? :female : :male)
  [user, profile]
end

alice, alice_profile = member('alice', name: 'Alice Test', gender: :female, phone: '+8801711000001', nid: 'TESTNID0001')
bob,   bob_profile   = member('bob',   name: 'Bob Test',   gender: :male,   phone: '+8801711000002', nid: 'TESTNID0002')
carol, carol_profile = member('carol', name: 'Carol Test', gender: :female, phone: '+8801711000003', nid: 'TESTNID0003')
# Dave and Erin are only used by the Report & Block tests
dave,  dave_profile  = member('dave',  name: 'Dave Test',  gender: :male,   phone: '+8801711000004', nid: 'TESTNID0004')
erin,  erin_profile  = member('erin',  name: 'Erin Test',  gender: :female, phone: '+8801711000005', nid: 'TESTNID0005')
# Dave and Erin can chat, so the tests can check blocking closes the chat
ChatFriendship.create!(marriage_profile_id: dave_profile.id, chat_friend_id: erin_profile.id, status: :accepted)
ChatFriendship.create!(marriage_profile_id: erin_profile.id, chat_friend_id: dave_profile.id, status: :accepted)

# Records on Bob's profile, used to check other members can't change them
bob_family = bob_profile.family_members.create!(
  name: 'Bob Test Senior', relation: FamilyMember.relations.keys.first,
  occupation: :business, residence_type: :owned, permanent_address: 'E2E Village Secret Road'
)
# Private details: only Bob may ever see these
bob_profile.update_columns(present_address: 'House 12, E2E Secret Lane')
bob_profile.update_columns(about_my_self: "I am a simple, positive-minded and ambitious person who believes in honesty, mutual respect and strong family values. I enjoy learning new things and exploring different perspectives.\n\nI value kindness and a good sense of humour.", special_circumstances: 'None')
bob_education = bob_profile.academic_informations.create!(degree: 'BSc', institution: 'Test University')

# Alice and Bob are already connected so they can chat
alice_profile.friend_request(bob_profile)
bob_profile.accept_request(alice_profile)
ChatFriendship.where(marriage_profile_id: [alice_profile.id, bob_profile.id]).delete_all
ChatFriendship.create!(marriage_profile_id: alice_profile.id, chat_friend_id: bob_profile.id, status: :accepted)
ChatFriendship.create!(marriage_profile_id: bob_profile.id, chat_friend_id: alice_profile.id, status: :accepted)

# Erin has sent Bob a Kobul he hasn't answered yet: accepting it opens their chat
erin_profile.friend_request(bob_profile)

# A chat whose other member's profile was deleted (left with only Dave in it): Dave's
# dashboard and messages must still open (this once gave a 500 error)
ChatRoom.where(id: dave_profile.chat_room_users.select(:chat_room_id)).destroy_all
ChatRoomUser.create!(chat_room: ChatRoom.create!(is_private: true), marriage_profile: dave_profile)

# Two dashboard ads: a partner ad, and a butterfly offer that links to the purchase page
Ad.where("title LIKE 'E2E %'").destroy_all
[['E2E Partner ad', :home_page_bottom, 'https://example.com/photographer'],
 ['E2E Butterfly offer', :home_page_top, '/orders/new'],
 ['E2E Profile ad', :profile_page, 'https://example.com/sponsor']].each do |title, location, url|
  ad = Ad.new(title: title, location: location, url: url, status: :active)
  ad.image.attach(io: File.open(FIXTURES.join('test-id-card.png')), filename: "#{title.parameterize}.png")
  ad.save!
end

# Two assisted services, written the way Admin's editor saves them
AssistedService.where("name LIKE 'E2E %'").destroy_all
service = AssistedService.create!(name: 'E2E Personalized Matchmaking', page_title: 'Personalized Matchmaking Services', price: 100_000, display_order: 1,
  page_content: '<p>Enjoy a service made just for you. From the moment you join, we help you set up your profile and connect with the right people.</p>' \
                '<p><strong>1. Profile Setup</strong><br>We help you create a clear and attractive profile that shows who you are.</p>' \
                '<p><strong>2. Managing Opportunities</strong><br>Your matchmaker shortlists suitable profiles and arranges introductions.</p>' \
                '<ul><li>Dedicated matchmaker</li><li>Verified badge</li></ul>')
AssistedService.create!(name: 'E2E Profile Verification', page_title: 'Profile Verification', price: 2_000, display_order: 2,
  page_content: '<p>We check your identity documents and add a Verified badge.</p>')

# A Wedding Shopping listing with two pictures
MarketPlace.where("name LIKE 'E2E %'").destroy_all
honeymoon = MarketPlaceType.find_or_create_by!(name: 'Honeymoon')
listing = MarketPlace.new(name: 'E2E Trip & Deal', cost: 10_000, status: :approved, location: 'khulna', market_place_type: honeymoon,
  service_coverage: 'All over Bangladesh', link: 'https://www.tripndeal.com',
  about: "We plan honeymoons that feel made for you.\n\nBeaches, cities or mountains: we take care of the details.",
  facility: "Flights and hotels\nVisa help", policy: 'Free changes up to 7 days before travel.', experience: '10 years of honeymoon planning.')
listing.image.attach(io: File.open(FIXTURES.join('test-id-card.png')), filename: 'listing.png')
listing.image2.attach(io: File.open(FIXTURES.join('test-id-card.png')), filename: 'listing2.png')
listing.save!

# About page sections, one plain-typed and one from the Word-style editor
About.where("content_type LIKE 'E2E %' OR content_type IN ('Who we are','What we do')").destroy_all
About.create!(content_type: 'Who we are', display_order: 1,
  content: "Bolo Kobul is your all-in-one platform for finding your soulmate and planning your dream wedding.\n\nFinding your perfect partner is just the beginning.")
About.create!(content_type: 'What we do', display_order: 2,
  content: '<p><strong>Three Kobuls. One lifetime.</strong></p><ul><li>Kobul to Talk</li><li>Kobul to Commit</li><li>Kobul for Life</li></ul>')

# FAQ and Terms sections for the help and legal pages
Faq.where("title LIKE 'E2E %'").destroy_all
Faq.create!(title: 'E2E How It Works', display_order: 1,
  content: '<p><strong>How does Bolo Kobul work?</strong></p><p>Create a free profile and send a Kobul.</p><p><strong>What are butterflies?</strong></p><p>Butterflies are used to send Kobuls.</p>')
Faq.create!(title: 'E2E Chat', display_order: 2, content: '<p><strong>Who can I chat with?</strong></p><p>Anyone whose Kobul you accepted.</p>')
Blog.where("title LIKE 'E2E %'").destroy_all
Blog.create!(title: 'E2E Story without a photo', email: 'e2e@example.com', story: '<p>We met on Bolo Kobul.</p>', status: :approved, story_type: :blog)
TermsOfUse.where("title LIKE '%E2E%'").destroy_all
[['1 E2E Introduction', 'Welcome to Bolo Kobul.'], ['2.1 E2E Membership', 'Membership is free.'], ['2.2 E2E Kobuls', 'A Kobul stays open for 7 days.']].each_with_index do |(title, text), i|
  TermsOfUse.create!(title: title, content: "<p>#{text}</p>", display_order: 900 + i)
end

admin = AdminUser.find_or_initialize_by(email: 'admin@example.com')
admin.password = admin.password_confirmation = PASSWORD
admin.role = 'super_admin' if admin.respond_to?(:role=)
admin.save!

puts({
  members: { alice: alice_profile.slug, bob: bob_profile.slug, carol: carol_profile.slug,
             dave: dave_profile.slug, erin: erin_profile.slug },
  unique_ids: { carol: carol_profile.unique_id, erin: erin_profile.unique_id },
  bob_family_member_id: bob_family.id, bob_academic_information_id: bob_education.id,
  alice_user_slug: alice.slug, assisted_service_id: service.id, market_place_id: listing.id,
  password: PASSWORD, admin: admin.email
}.to_json)
