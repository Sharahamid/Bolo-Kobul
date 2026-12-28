# Read-only health check of the website's code. Changes nothing.
#   RAILS_ENV=production bin/rails runner script/site_check.rb
require 'net/http'
require 'set'
Rails.application.eager_load!
root = Rails.root
out = ->(t) { puts t }
issues = Hash.new { |h, k| h[k] = [] }

# 1. Routes pointing to controller actions that don't exist
routes = Rails.application.routes.routes.map { |r| [r.defaults[:controller], r.defaults[:action], r.verb, r.path.spec.to_s] }
          .select { |c, a, _, _| c && a && !c.start_with?('rails/', 'active_storage/', 'action_mailbox/', 'turbo/') }
routes.uniq.each do |c, a, v, p|
  klass = "#{c.camelize}Controller".safe_constantize
  if klass.nil?
    issues['Route to a missing controller'] << "#{v} #{p} -> #{c}##{a}"
  elsif !klass.action_methods.include?(a.to_s) && !klass.new.respond_to?(a, true) &&
        !root.glob("app/views/#{c}/#{a}.*").any?
    issues['Route to a missing action'] << "#{v} #{p} -> #{c}##{a}"
  end
end

# 2. Controller actions that no route reaches (dead code)
routed = routes.map { |c, a, _, _| "#{c}##{a}" }.to_set
ApplicationController.descendants.each do |k|
  next if k.name.nil? || k.abstract? || k.name =~ /Admin|Devise|Sessions|Passwords|Registrations|Omniauth|Exception|Ckeditor|Shaheer/
  next unless k.instance_method(k.public_instance_methods(false).first || :to_s).source_location.to_a.first.to_s.start_with?(root.to_s + '/app/') rescue next
  c = k.controller_path
  (k.public_instance_methods(false).map(&:to_s) & k.action_methods.to_a).each do |a|
    issues['Action no link or route can reach'] << "#{c}##{a}" unless routed.include?("#{c}##{a}")
  end
end

# 3. Link helpers used in the code that don't exist (would crash that page)
helpers = Rails.application.routes.url_helpers
engines = %w[main_app rails_blob rails_representation rails_storage rails_direct_uploads rails_service_blob rails_disk_service]
seen = Set.new
root.glob('app/{views,controllers,helpers,mailers,models,admin,services}/**/*.{rb,erb,arb}').each do |f|
  File.read(f).scan(/\b([a-z][a-z0-9_]*?)_(path|url)\b/).each do |name, kind|
    h = "#{name}_#{kind}"
    next if seen.include?(h) || %w[request image asset video audio javascript stylesheet font polymorphic redirect root_url full_url avatar file cdn base].any? { |x| name.start_with?(x) || name == x }
    seen << h
    next if helpers.method_defined?(h) || engines.any? { |e| name.start_with?(e) } || name =~ /^(new_|edit_)?(admin|shaheer10inara20)_/ && helpers.method_defined?(h)
    next if %w[after_sign_in after_sign_out after_sign_up after_inactive_sign_up after_resetting_password after_update after_confirmation signed_in_root after_omniauth_failure stored_location_for back return image photo profile_image video thumb].include?(name)
    issues['Link name not defined (check)'] << "#{h}  (#{f.relative_path_from(root)})"
  end
end

# 4. Page pieces (partials) asked for but missing
lookup = ActionView::LookupContext.new(ActionController::Base.view_paths)
root.glob('app/views/**/*.erb').each do |f|
  dir = f.dirname.relative_path_from(root.join('app/views')).to_s
  File.read(f).scan(/render\s*\(?\s*(?:partial:\s*)?['"]([a-z0-9_\/]+)['"]/).flatten.uniq.each do |p|
    name = p.include?('/') ? p : "#{dir}/#{p}"
    prefix, base = File.split(name)
    ok = lookup.exists?(base, [prefix], true) || lookup.exists?(base, [prefix], false)
    issues['Missing page piece'] << "#{name}  (in #{f.relative_path_from(root)})" unless ok
  end
end

# 5. Text labels used but missing in English or Bangla (show as "translation missing")
keys = Set.new
root.glob('app/**/*.{rb,erb,arb}').each { |f| File.read(f).scan(/\bt\(\s*['"]([a-z0-9_.]+)['"]/).each { |m| keys << m[0] if m[0].include?('.') } }
keys.each do |k|
  %i[en bn].each do |loc|
    issues["Missing #{loc.to_s.upcase} text"] << k unless I18n.exists?(k, loc)
  end
end

# 6. Public pages: follow every internal link from the home page (as a visitor, read-only)
skip = /sign_out|logout|destroy|delete|unsubscribe|accept|reject|cancel|mark|remove|block|toggle|\/admin|shaheer10inara20|sidekiq|auth\/|\.pdf$|\.(jpg|png|webp|svg)$/
queue = ['/']; done = Set.new; bad = []
http = Net::HTTP.new('bolokobul.com', 443); http.use_ssl = true; http.read_timeout = 20; http.start
while (path = queue.shift) && done.size < 250
  next if done.include?(path) || path =~ skip
  done << path
  begin
    res = http.request(Net::HTTP::Get.new(path, 'User-Agent' => 'BK-site-check'))
  rescue StandardError => e
    bad << "#{path} -> #{e.class}"; next
  end
  code = res.code.to_i
  bad << "#{path} -> #{code}" if code >= 400
  next unless code == 200 && res['content-type'].to_s.include?('html')
  res.body.scan(/href=["'](\/[^"'#?]*)/).flatten.uniq.each { |l| queue << (l.chomp('/').presence || '/') unless done.include?(l) }
end
http.finish
issues['Public page not working'] = bad

out.call "===== Bolo Kobul site check (#{Time.current.strftime('%d %b %Y %H:%M')}) ====="
out.call "Public pages visited: #{done.size}"
if issues.values.all?(&:empty?)
  out.call 'No problems found.'
else
  issues.each do |k, v|
    next if v.empty?
    out.call "\n#{k} (#{v.size}):"
    v.uniq.first(40).each { |x| out.call "  - #{x}" }
  end
end
out.call '===== End ====='
