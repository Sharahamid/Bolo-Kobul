require 'open3'
require 'tmpdir'

# A one-page "mini biodata" PDF of a profile, for sharing (e.g. on WhatsApp).
#
# Privacy: no name, photo, phone number, e-mail, company or institution name, family
# members' names or street address. Places show only the city and country.
#
# Copy protection: the whole page is drawn as ONE picture (there is no text in the PDF
# to select or copy), covered with Bolo Kobul logos and "Shared by <ID>" so a copy that
# circulates shows who shared it. (No file can stop a screenshot; the watermark is what
# traces it.)
class MiniBiodata
  W = 1240 # A4 at 150 dpi
  H = 1754
  FONTS = Rails.root.join('vendor', 'fonts')
  REGULAR = FONTS.join('Poppins-Regular.ttf').to_s
  SEMI = FONTS.join('Poppins-SemiBold.ttf').to_s
  BOLD = FONTS.join('Poppins-Bold.ttf').to_s
  ICON = Rails.root.join('public', 'icons', 'icon-512.png').to_s
  LOGO = Rails.root.join('app', 'assets', 'images', 'bk_logo.png').to_s
  BROWN = '#4A2A05'.freeze
  GOLD = '#C99A16'.freeze

  class Error < StandardError; end

  def initialize(profile, shared_by)
    @p = profile
    @shared_by = shared_by
    @h = ApplicationController.helpers
  end

  def to_pdf
    Dir.mktmpdir('bk-biodata') do |dir|
      tile = File.join(dir, 'tile.png')
      page = File.join(dir, 'page.png')
      jpg = File.join(dir, 'page.jpg')
      run(watermark_tile_args(tile))
      run(page_args(page))
      # Logos and "Shared by" repeated across the whole page
      marked = File.join(dir, 'marked.png')
      run_tool('composite', ['-tile', tile, page, marked])
      run([marked, '-colorspace', 'sRGB', '-depth', '8', '-quality', '80', jpg])
      self.class.jpeg_to_pdf(File.binread(jpg), W, H, "Bolo Kobul biodata #{@p.unique_id}")
    end
  end

  # The facts shown, in English (the picture can't draw Bangla letters correctly)
  def sections
    I18n.with_locale(:en) do
      [
        ['About', [
          ['Profile ID', @p.unique_id],
          ['Age', (@p.age ? "#{@p.age} years" : nil)],
          ['Height', height],
          ['Marital status', enum(:marriage_profile, :marital_status, @p.marital_status)],
          ['Religion', religion],
          ['Blood group', @p.blood_group.presence],
          ['Complexion', enum(:appearance, :complexion, @p.appearance&.complexion)],
          ['Body type', enum(:appearance, :body_type, @p.appearance&.body_type)]
        ]],
        ['Location', [
          ['Home town', place(@p.hometown, @p.try(:hometown_city), @p.try(:hometown_country))],
          ['Lives in', place(@p.present_location, @p.try(:present_location_city), @p.try(:present_location_country))],
          ['Can relocate', relocate]
        ]],
        ['Education & work', [
          ['Highest education', enum(:marriage_profile, :highest_education_level, @p.highest_education_level)],
          *degrees.each_with_index.map { |d, i| [i.zero? ? 'Degrees' : '', d] },
          ['Occupation', occupation],
          ['Designation', current_job&.designation.presence]
        ]],
        ['Family', [
          ['Family type', enum(:marriage_profile, :family_type, @p.family_type)],
          ['Family status', enum(:marriage_profile, :family_status, @p.family_status)],
          ['Family values', enum(:marriage_profile, :family_values, @p.family_values)],
          *family_rows
        ]]
      ].map { |title, rows| [title, rows.select { |_l, v| v.present? }] }.reject { |_t, rows| rows.empty? }
    end
  end

  # A PDF holding one JPEG picture as a full A4 page (no text layer at all)
  def self.jpeg_to_pdf(jpeg, width, height, title)
    pw = 595.28
    ph = 841.89
    content = "q #{pw} 0 0 #{ph} 0 0 cm /Im0 Do Q"
    objs = []
    objs << '<< /Type /Catalog /Pages 2 0 R >>'
    objs << '<< /Type /Pages /Kids [3 0 R] /Count 1 >>'
    objs << "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 #{pw} #{ph}] /Resources << /XObject << /Im0 4 0 R >> >> /Contents 5 0 R >>"
    objs << [:stream, "<< /Type /XObject /Subtype /Image /Width #{width} /Height #{height} /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length #{jpeg.bytesize} >>", jpeg]
    objs << [:stream, "<< /Length #{content.bytesize} >>", content]
    safe_title = title.to_s.gsub(/[()\\]/, '')
    objs << "<< /Title (#{safe_title}) /Producer (Bolo Kobul) >>"

    out = "%PDF-1.4\n%\xE2\xE3\xCF\xD3\n".b
    offsets = []
    objs.each_with_index do |obj, i|
      offsets << out.bytesize
      out << "#{i + 1} 0 obj\n".b
      if obj.is_a?(Array)
        out << "#{obj[1]}\nstream\n".b << obj[2].b << "\nendstream\n".b
      else
        out << "#{obj}\n".b
      end
      out << "endobj\n".b
    end
    xref = out.bytesize
    out << "xref\n0 #{objs.size + 1}\n0000000000 65535 f \n".b
    offsets.each { |o| out << format("%010d 00000 n \n", o).b }
    out << "trailer\n<< /Size #{objs.size + 1} /Root 1 0 R /Info #{objs.size} 0 R >>\nstartxref\n#{xref}\n%%EOF\n".b
    out
  end

  private

  def run(args)
    run_tool('convert', args)
  end

  # ImageMagick 7 has one "magick" program; version 6 has "convert" and "composite"
  def run_tool(tool, args)
    cmd = magick7? ? ['magick', *(tool == 'convert' ? [] : [tool]), *args] : [tool, *args]
    _out, err, status = Open3.capture3(*cmd)
    raise Error, "image step failed: #{err.to_s[0, 300]}" unless status.success?
  end

  def magick7?
    @magick7 = system('which magick > /dev/null 2>&1') if @magick7.nil?
    @magick7
  end

  # ImageMagick reads "%" and a leading "@" in text as commands: make text plain
  def safe(text)
    t = text.to_s.gsub(/[\r\n\t]+/, ' ').gsub('\\', '/').gsub('%', '%%')
    t.start_with?('@') ? " #{t}" : t
  end

  def sharer_id
    @shared_by&.unique_id || 'Bolo Kobul'
  end

  def watermark_tile_args(path)
    text = "Shared by #{sharer_id}"
    ['-size', '400x290', '-background', 'none', 'xc:none', '-alpha', 'set',
     '(', LOGO, '-resize', '110x110', '-alpha', 'set', '-channel', 'A', '-evaluate', 'multiply', '0.24', '+channel', ')',
     '-geometry', '+24+18', '-composite',
     '-font', BOLD, '-pointsize', '24', '-fill', 'rgba(65,36,2,0.30)',
     '-annotate', '-24x-24+140+215', safe(text),
     '-pointsize', '17', '-fill', 'rgba(153,108,10,0.30)',
     '-annotate', '-24x-24+30+282', safe("bolokobul.com · #{text}"),
     "PNG32:#{path}"]
  end

  def page_args(path)
    a = ['-size', "#{W}x#{H}", 'xc:#FFFBF2']
    # Header band
    a += ['-fill', BROWN, '-draw', "rectangle 0,0 #{W},260"]
    a += ['-fill', '#FFFBF2', '-draw', 'roundrectangle 72,45 252,225 28,28']
    a += ['(', ICON, '-resize', '160x160', ')', '-geometry', '+82+55', '-composite']
    a += text(290, 62, 'BOLO KOBUL', BOLD, 26, '#FFC94D')
    a += text(290, 100, 'Mini biodata', BOLD, 54, '#FFFFFF')
    a += text(290, 182, "Profile ID #{@p.unique_id}", SEMI, 28, '#F3DFB0')
    a += text(W - 80, 66, 'Private', SEMI, 22, '#F3DFB0', 'NorthEast')

    # Two columns of section cards
    secs = sections
    left, right = split_columns(secs)
    col_w = (W - 80 * 2 - 40) / 2
    [[left, 80], [right, 80 + col_w + 40]].each do |col, x|
      y = 300
      col.each do |title, rows|
        lines = rows.sum { |_l, v| wrap(v).size }
        h = 74 + lines * 46 + 20
        a += ['-fill', '#FFFFFF', '-stroke', '#EADBB8', '-strokewidth', '2',
              '-draw', "roundrectangle #{x},#{y} #{x + col_w},#{y + h} 18,18", '-stroke', 'none']
        a += ['-fill', GOLD, '-draw', "rectangle #{x + 24},#{y + 56} #{x + 64},#{y + 59}"]
        a += text(x + 24, y + 16, title.upcase, BOLD, 26, BROWN)
        ry = y + 78
        rows.each do |label, value|
          a += text(x + 24, ry + 2, label, REGULAR, 21, '#8A7452') if label.present?
          wrap(value).each_with_index do |line, i|
            a += text(x + 235, ry + i * 46, line, SEMI, 24, '#2B2016')
          end
          ry += wrap(value).size * 46
        end
        y += h + 26
      end
    end

    # Footer
    a += ['-fill', BROWN, '-draw', "rectangle 0,#{H - 150} #{W},#{H}"]
    a += text(80, H - 128, "Shared by #{sharer_id} on #{Date.current.strftime('%-d %B %Y')}", SEMI, 24, '#FFFFFF')
    a += text(80, H - 86, 'For private viewing only. Names, photos, phone numbers and addresses stay private.', REGULAR, 19, '#F3DFB0')
    a += text(80, H - 52, "See more on bolokobul.com  ·  search Profile ID #{@p.unique_id}", SEMI, 20, '#FFC94D')
    a + [path]
  end

  def text(x, y, str, font, size, color, gravity = 'NorthWest')
    ['-gravity', gravity, '-font', font, '-pointsize', size.to_s, '-fill', color,
     '-annotate', "+#{gravity == 'NorthEast' ? W - x : x}+#{y}", safe(str), '-gravity', 'NorthWest']
  end

  # Values wrap to at most two lines of about 24 characters
  def wrap(value, width = 21)
    words = value.to_s.split
    lines = ['']
    words.each do |w|
      if (lines.last + ' ' + w).strip.length > width && lines.last.present?
        lines << w
      else
        lines[-1] = (lines.last + ' ' + w).strip
      end
    end
    lines = lines.first(2)
    lines[-1] = lines[-1][0, width - 1] + '…' if lines.last.length > width
    lines
  end

  # Balance the cards between the two columns by height
  def split_columns(secs)
    left = []
    right = []
    lh = rh = 0
    secs.each do |s|
      h = 94 + s[1].sum { |_l, v| wrap(v).size } * 46
      if lh <= rh then left << s; lh += h else right << s; rh += h end
    end
    [left, right]
  end

  def enum(model, attr, value)
    value.present? ? @h.enum_label(model, attr, value) : nil
  rescue StandardError
    value.to_s.humanize
  end

  def height
    return nil if @p.height_ft.blank?
    "#{@p.height_ft}'#{@p.height_inch.to_i}\""
  end

  def religion
    r = @p.religion.presence || @p.cultural_value&.religion
    r.present? ? @h.religion_label(r) : nil
  rescue StandardError
    r.to_s.humanize
  end

  def place(district, city, country)
    @h.place_label(district, city, country).presence
  end

  def relocate
    v = @p.cultural_value&.willing_to_relocate
    return nil if v.nil?
    @h.choice_label(:boolean_data, User::BOOLEAN_DATA.keys[v.to_i]) rescue nil
  end

  def current_job
    @current_job ||= @p.occupations.order(:id).select { |o| o.working_currently && o.end_date.nil? }.last || @p.occupations.order(:id).last
  end

  def occupation
    job = current_job
    job&.name.present? ? @h.occupation_label(job.name) : nil
  rescue StandardError
    job&.name.to_s.humanize
  end

  # Degree names only (no institution names)
  def degrees
    @p.academic_informations.order(:id).map { |a| a.degree.to_s.strip }.reject(&:blank?).uniq.first(3)
  end

  # Relation and occupation only, never names or addresses
  def family_rows
    @p.family_members.order(:id).first(6).map do |m|
      relation = m.relation.present? ? enum(:family_member, :relation, m.relation) : 'Family member'
      job = m.occupation.present? ? enum(:family_member, :occupation, m.occupation) : nil
      [relation, job || '—']
    end
  end
end
