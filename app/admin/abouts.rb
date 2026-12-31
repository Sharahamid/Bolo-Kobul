ActiveAdmin.register About do
  menu parent: 'Website', priority: 1, label: 'About page'
  config.filters = false
  permit_params :content, :content_type, :display_order, :content_bn, :content_type_bn
  # actions :all, :except => [:new, :create, :destroy]

  config.sort_order = 'display_order_asc'

  index do
    id_column
    column('Section') { |a| a.content_type }
    column('Section (Bangla)') { |a| a.content_type_bn }
    column('Preview') { |a| admin_preview(a.content) }
    column :display_order
    column('Updated') { |a| a.updated_at.in_time_zone('Asia/Dhaka').strftime('%-d %b %Y') }
    actions
  end

  # Same Word-style editor as Terms and Privacy, so headings, bold and new lines are kept
  form do |f|
    f.semantic_errors
    f.inputs do
      input :content_type, as: :string, label: 'Section'
      input :content, as: :ckeditor, label: false
      input :content_type_bn, as: :string, label: 'Section (Bangla)', hint: 'Leave empty to show the English heading.'
      input :content_bn, as: :ckeditor, label: 'Content (Bangla) — leave empty to show the English content'
      input :display_order, as: :number
    end
    f.actions
  end
end
