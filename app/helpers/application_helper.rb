module ApplicationHelper
  # Google's format (schema.org JSON-LD) for the organisation: lets search results show
  # the Bolo Kobul name and logo
  def organization_json_ld
    data = {
      '@context' => 'https://schema.org',
      '@type' => 'Organization',
      'name' => 'Bolo Kobul',
      'alternateName' => 'বলো কবুল',
      'url' => 'https://bolokobul.com',
      'logo' => 'https://bolokobul.com/icons/icon-512.png',
      'description' => 'Bolo Kobul is a Bangladeshi matrimony platform for meaningful, family-friendly matchmaking.',
      'sameAs' => ['https://www.facebook.com/BoloKobulLtd', 'https://www.instagram.com/bolokobul/']
    }
    json_ld_tag(data)
  end

  # Google's FAQ format, built from the questions and answers on the FAQ page. In each
  # FAQ section a question is a line ending in "?"; its answer is the text after it.
  def faq_json_ld(faqs)
    items = faqs.flat_map { |faq| faq_pairs(faq.content) }
    return ''.html_safe if items.empty?

    json_ld_tag('@context' => 'https://schema.org', '@type' => 'FAQPage',
                'mainEntity' => items.map { |q, a| { '@type' => 'Question', 'name' => q,
                                                     'acceptedAnswer' => { '@type' => 'Answer', 'text' => a } } })
  end

  def faq_pairs(html)
    blocks = Nokogiri::HTML.fragment(html.to_s).css('p, li, h2, h3, h4, h5, h6')
                           .reject { |el| el.ancestors.any? { |a| %w[p li].include?(a.name) } }
    pairs = []
    blocks.each do |el|
      text = el.text.gsub(/\s+/, ' ').strip
      next if text.empty?

      if text.end_with?('?', '؟')
        pairs << [text, +'']
      elsif pairs.any?
        pairs.last[1] << ' ' unless pairs.last[1].empty?
        pairs.last[1] << text
      end
    end
    pairs.reject { |_q, a| a.empty? }
  end

  def json_ld_tag(data)
    tag.script(data.to_json.gsub('</', '<\\/').html_safe, type: 'application/ld+json')
  end

  # Form wording for a marriage profile: "Full Name" on the member's own profile,
  # "Candidate's Full Name" when a parent, relative or friend creates it (form.candidate.*).
  # A key without a dot is a form.* key ("heading" -> form.heading / form.candidate.heading);
  # a full key such as "section_form.do_you_smoke" uses for_candidate.section_form.do_you_smoke.
  def profile_t(key, profile, **options)
    key = key.to_s
    own_key = key.include?('.') ? key : "form.#{key}"
    return t(own_key, **options) if profile.nil? || profile.own_profile?

    candidate_key = key.include?('.') ? "for_candidate.#{key}" : "form.candidate.#{key}"
    t(candidate_key, **options, default: t(own_key, **options))
  end

  # Ads that sell butterflies (they link to the purchase page) are hidden inside the
  # Play Store app; partner ads still show there
  def ad_class(ad)
    ad.url.to_s.match?(%r{/orders(/new)?\b|butterfl}i) ? 'bk-purchase' : ''
  end

  def about_page_ad?
    Ad.active.about_us_page.first&.image&.attached?
  end

  def get_date_format(date)
    date = date.localtime
    return local_date(date) if I18n.locale == :bn

    date.strftime("%b %d, %Y")
  end

  def get_datetime_format(datetime)
    date = datetime.localtime
    return "#{local_date(date)}, #{local_digits(date.strftime('%-l:%M'))} #{date.hour < 12 ? 'এএম' : 'পিএম'}" if I18n.locale == :bn

    date.strftime("%d %b %Y %l:%M %p")
  end

  # Formatting that stored rich text (blogs, FAQs, policies, notifications...) may keep.
  # Anything that can run code - scripts, event handlers like onclick, javascript: links,
  # iframes, forms - is removed.
  RICH_TEXT_TAGS = (Rails::Html::SafeListSanitizer.allowed_tags.to_a +
                    %w[table thead tbody tfoot tr td th caption colgroup col u s strike font center figure figcaption]).freeze
  RICH_TEXT_ATTRIBUTES = (Rails::Html::SafeListSanitizer.allowed_attributes.to_a +
                          %w[style target rel colspan rowspan align color size]).freeze

  def safe_html(html)
    sanitize(html.to_s, tags: RICH_TEXT_TAGS, attributes: RICH_TEXT_ATTRIBUTES)
  end

  # Text for the FAQ, Terms, Privacy, Safety tips and About pages. Paragraphs that only
  # hold a space (left by the admin editor) are dropped, so there are no uneven blank gaps.
  def doc_html(html)
    text = html.to_s
    # Text typed or pasted into a plain box has no paragraph tags: keep its line
    # breaks (blank line = new paragraph, single line break = new line)
    text = simple_format(text, {}, sanitize: false) unless text.match?(%r{<(p|br|div|li|h[1-6]|table|ul|ol)\b}i)
    text = text.gsub(%r{<p[^>]*>(?:\s|&nbsp;|&#160;|\u00A0|<br\s*/?>)*</p>}i, '')
                .gsub(%r{(?:<br\s*/?>\s*){3,}}i, '<br><br>')
    safe_html(text)
  end

  # Section number and title for the Terms, Privacy and Safety pages, from a title such
  # as "3.7 BK+ Membership" or "৩.৭ BK+ মেম্বারশিপ" (English or Bangla digits). Titles
  # without a number get their place in the list.
  def doc_section(title, index)
    title = title.to_s.strip
    ascii = title.tr('০১২৩৪৫৬৭৮৯', '0123456789')
    num = ascii[/\A\d+(\.\d+)?/]
    name = num ? title.sub(/\A[\d০-৯]+(?:\.[\d০-৯]+)?\.?\s*/, '') : title
    [local_digits(num || (index + 1).to_s), name]
  end

  # Stories typed in a plain text box: blank lines become paragraphs and single line
  # breaks are kept. Stories already written as HTML (paragraph/line-break tags) keep
  # their own layout.
  def formatted_story(text)
    text = text.to_s
    return safe_html(text) if text.match?(%r{<(p|br|div|li|h[1-6]|table)\b}i)

    safe_html(simple_format(text, {}, sanitize: false))
  end

  def format_date_chat(date)
    local_time_tag(date, :day)
  end

  def format_date_messaging(date)
    local_time_tag(date, :message)
  end

  # WhatsApp-style ticks under my own messages: one grey = sent, two grey = delivered,
  # two blue = read. public JS (room_channel.js) draws the same marks live.
  MESSAGE_TICK_PATHS = {
    sent: 'M4 8.5l3 3 6-7',
    double: 'M1 8.5l3 3 6-7M7.5 11.5l6-7'
  }.freeze

  def message_ticks(message, status)
    color = status == :read ? '#34B7F1' : '#9aa0a6'
    path = status == :sent ? MESSAGE_TICK_PATHS[:sent] : MESSAGE_TICK_PATHS[:double]
    label = { sent: 'Sent', delivered: 'Delivered', read: 'Read' }[status]
    content_tag(:span, class: 'bk-ticks', title: label, 'aria-label': label,
                       data: { created: message.created_at.utc.iso8601(3), status: status },
                       style: 'display:inline-flex; vertical-align:middle; margin-left:4px;') do
      content_tag(:svg, tag(:path, d: path, fill: 'none', stroke: color, 'stroke-width': 1.6,
                                   'stroke-linecap': 'round', 'stroke-linejoin': 'round'),
                  width: 16, height: 12, viewBox: '0 0 16 14', 'aria-hidden': true)
    end
  end

  # Inside the Google Play app, notifications don't invite members to buy butterflies
  # (Google Play's payments policy): "...left. Get more ...! <a href='/orders/new'>...</a>"
  # becomes "...left."
  def notification_text(content)
    if play_store_app?
      content = content.to_s
                       .gsub(%r{\s*<a [^>]*href=['"]/orders/new['"][^>]*>.*?</a>}im, '')
                       .gsub(/\s*(Purchase|Get) more\b[^.!<]*[.!]/i, '')
                       .strip
    end
    # Older notifications ended with "<3": shown as a gold heart instead
    content = content.to_s.gsub(/\s*<3\z/, ' 💛')
    content = current_kobul_wording(content)
    I18n.locale == :bn ? bangla_notification(content) : content
  end

  # Notifications saved before 31 Dec 2026 talk about a 1st and 2nd Kobul. Now an accepted
  # Kobul opens the chat straight away, so the old wording is shown the current way.
  def current_kobul_wording(content)
    content.to_s
           .gsub(/accepted your (?:1st )?Kobul! Send a 2nd Kobul to start chatting\./, 'accepted your Kobul! You can chat now.')
           .gsub(/\.\s*Send (?:a )?2nd Kobul to start chatting\.?/, '. You can chat now.')
           .gsub(/did not accept your 2nd Kobul/, 'did not accept your Kobul')
           .gsub(/(cancel{1,2}ed your) 2nd Kobul/, '\1 Kobul')
           .gsub(/'s 2nd Kobul request/, "'s Kobul request")
           .gsub(/\b(?:1st|2nd) Kobul\b/, 'Kobul')
  end

  # A time shown in the viewer's own time zone: public/local-times.js rewrites it in the
  # browser. Without JavaScript it shows Bangladesh time.
  def local_time_tag(time, format)
    return '' if time.blank?

    time = time.in_time_zone
    text = format == :day ? time.strftime('%b %d') : time.strftime('%b %e, %l:%M %p').squish
    content_tag(:time, text, datetime: time.utc.iso8601, class: 'js-local-time', data: { format: format })
  end

end
