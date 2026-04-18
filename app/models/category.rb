# == Schema Information
#
# Table name: categories
#
#  id                     :bigint           not null, primary key
#  description            :text
#  icon                   :string           default("")
#  locale                 :string           default("en")
#  name                   :string
#  position               :integer
#  slug                   :string           not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  account_id             :integer          not null
#  associated_category_id :bigint
#  parent_category_id     :bigint
#  portal_id              :integer          not null
#
# Indexes
#
#  index_categories_on_associated_category_id         (associated_category_id)
#  index_categories_on_locale                         (locale)
#  index_categories_on_locale_and_account_id          (locale,account_id)
#  index_categories_on_parent_category_id             (parent_category_id)
#  index_categories_on_slug_and_locale_and_portal_id  (slug,locale,portal_id) UNIQUE
#
class Category < ApplicationRecord
  paginates_per Limits::CATEGORIES_PER_PAGE
  belongs_to :account
  belongs_to :portal
  has_many :folders, dependent: :destroy_async
  has_many :articles, dependent: :nullify
  has_many :category_related_categories,
           class_name: :RelatedCategory,
           dependent: :destroy_async
  has_many :related_categories,
           through: :category_related_categories,
           class_name: :Category,
           dependent: :nullify
  has_many :sub_categories,
           class_name: :Category,
           foreign_key: :parent_category_id,
           dependent: :nullify,
           inverse_of: 'parent_category'
  has_many :associated_categories,
           class_name: :Category,
           foreign_key: :associated_category_id,
           dependent: :nullify,
           inverse_of: 'root_category'
  belongs_to :parent_category, class_name: :Category, optional: true
  belongs_to :root_category,
             class_name: :Category,
             foreign_key: :associated_category_id,
             inverse_of: :associated_categories,
             optional: true

  before_validation :ensure_account_id
  validates :account_id, presence: true
  validates :slug, presence: true
  validates :name, presence: true
  validate :allowed_locales
  validate :parent_category_belongs_to_same_context
  validate :parent_category_does_not_create_cycle
  validates :locale, uniqueness: { scope: %i[slug portal_id],
                                   message: I18n.t('errors.categories.locale.unique') }
  accepts_nested_attributes_for :related_categories

  scope :search_by_locale, ->(locale) { where(locale: locale) if locale.present? }
  scope :root_categories, -> { where(parent_category_id: nil) }
  scope :ordered, -> { order(position: :asc, name: :asc) }

  def self.search(params)
    search_by_locale(params[:locale]).page(current_page(params)).order(position: :asc)
  end

  def self.current_page(params)
    params[:page] || 1
  end

  def self.update_positions(portal:, positions_hash:)
    return if positions_hash.blank?

    transaction do
      positions_hash.each do |category_id, new_position|
        portal.categories.find(category_id).update!(position: new_position)
      end
    end
  end

  def ancestor_categories
    ancestors = []
    current_category = parent_category
    visited_category_ids = {}

    while current_category.present? && !visited_category_ids[current_category.id]
      ancestors.unshift(current_category)
      visited_category_ids[current_category.id] = true
      current_category = current_category.parent_category
    end

    ancestors
  end

  def descendant_category_ids
    category_ids = []
    visited_category_ids = {}
    categories_to_visit = sub_categories.to_a

    until categories_to_visit.empty?
      category = categories_to_visit.shift
      next if visited_category_ids[category.id]

      visited_category_ids[category.id] = true
      category_ids << category.id
      categories_to_visit.concat(category.sub_categories.to_a)
    end

    category_ids
  end

  def category_ids_in_tree
    [id] + descendant_category_ids
  end

  def published_articles_in_tree
    portal.articles.published.where(category_id: category_ids_in_tree)
  end

  def descendant_published_articles_count
    published_articles_in_tree.count
  end

  def has_published_content_in_tree?
    descendant_published_articles_count.positive?
  end

  private

  def ensure_account_id
    self.account_id = portal&.account_id
  end

  def allowed_locales
    return if portal.blank?

    allowed_locales = portal.allowed_locale_codes

    return true if allowed_locales.include?(locale)

    errors.add(:locale, "#{locale} of category is not part of portal's #{allowed_locales}.")
  end

  def parent_category_belongs_to_same_context
    return if parent_category_id.blank?

    if parent_category.blank?
      errors.add(:parent_category_id, 'must exist')
      return
    end

    if parent_category.account_id != account_id
      errors.add(:parent_category_id, 'must belong to the same account')
    end

    if parent_category.portal_id != portal_id
      errors.add(:parent_category_id, 'must belong to the same portal')
    end

    return if parent_category.locale == locale

    errors.add(:parent_category_id, 'must use the same locale')
  end

  def parent_category_does_not_create_cycle
    return if parent_category_id.blank?

    if id.present? && parent_category_id.to_i == id
      errors.add(:parent_category_id, 'cannot reference itself')
      return
    end

    current_category = parent_category
    visited_category_ids = {}

    while current_category.present? && !visited_category_ids[current_category.id]
      if id.present? && current_category.id == id
        errors.add(:parent_category_id, 'cannot reference a descendant category')
        return
      end

      visited_category_ids[current_category.id] = true
      current_category = current_category.parent_category
    end
  end
end
