require 'rails_helper'

RSpec.describe Category do
  context 'with validations' do
    it { is_expected.to validate_presence_of(:account_id) }
    it { is_expected.to validate_presence_of(:name) }
  end

  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:portal) }
    it { is_expected.to have_many(:articles) }
    it { is_expected.to have_many(:sub_categories) }
    it { is_expected.to have_many(:associated_categories) }
    it { is_expected.to have_many(:related_categories) }
  end

  describe 'validations' do
    let!(:account) { create(:account) }
    let(:user) { create(:user, account_ids: [account.id], role: :agent) }
    let!(:portal) { create(:portal, account_id: account.id, config: { allowed_locales: ['en'] }) }

    it 'returns erros when locale is not allowed in the portal' do
      category = create(:category, slug: 'category_1', locale: 'en', portal_id: portal.id)
      expect(category).to be_valid
      category.update(locale: 'es')
      expect(category.errors.full_messages[0]).to eq("Locale es of category is not part of portal's [\"en\"].")
    end

    it 'allows a parent category from the same portal and locale' do
      parent_category = create(:category, slug: 'parent-category', locale: 'en', portal: portal)
      category = build(:category, slug: 'child-category', locale: 'en', portal: portal, parent_category: parent_category)

      expect(category).to be_valid
    end

    it 'rejects a parent category from another account' do
      other_account = create(:account)
      other_portal = create(:portal, account_id: other_account.id, config: { allowed_locales: ['en'] })
      parent_category = create(:category, slug: 'external-parent', locale: 'en', portal: other_portal)
      category = build(:category, slug: 'child-category', locale: 'en', portal: portal, parent_category: parent_category)

      expect(category).not_to be_valid
      expect(category.errors[:parent_category_id]).to include('must belong to the same account')
    end

    it 'rejects a parent category from another portal' do
      other_portal = create(:portal, account_id: account.id, config: { allowed_locales: ['en'] })
      parent_category = create(:category, slug: 'external-parent', locale: 'en', portal: other_portal)
      category = build(:category, slug: 'child-category', locale: 'en', portal: portal, parent_category: parent_category)

      expect(category).not_to be_valid
      expect(category.errors[:parent_category_id]).to include('must belong to the same portal')
    end

    it 'rejects a parent category from another locale' do
      portal.update!(config: { allowed_locales: %w[en es] })
      parent_category = create(:category, slug: 'english-parent', locale: 'en', portal: portal)
      category = build(:category, slug: 'spanish-child', locale: 'es', portal: portal, parent_category: parent_category)

      expect(category).not_to be_valid
      expect(category.errors[:parent_category_id]).to include('must use the same locale')
    end

    it 'rejects self parent assignments' do
      category = create(:category, slug: 'self-parent', locale: 'en', portal: portal)

      category.update(parent_category_id: category.id)

      expect(category.errors[:parent_category_id]).to include('cannot reference itself')
    end

    it 'rejects parent assignments that create cycles' do
      parent_category = create(:category, slug: 'cycle-parent', locale: 'en', portal: portal)
      child_category = create(:category, slug: 'cycle-child', locale: 'en', portal: portal, parent_category: parent_category)

      parent_category.update(parent_category: child_category)

      expect(parent_category.errors[:parent_category_id]).to include('cannot reference a descendant category')
    end
  end

  describe 'hierarchy helpers' do
    let!(:account) { create(:account) }
    let(:agent) { create(:user, account: account, role: :agent) }
    let!(:portal) { create(:portal, account_id: account.id, config: { allowed_locales: ['en'] }) }
    let!(:parent_category) { create(:category, slug: 'parent', locale: 'en', portal: portal) }
    let!(:child_category) { create(:category, slug: 'child', locale: 'en', portal: portal, parent_category: parent_category) }
    let!(:grandchild_category) { create(:category, slug: 'grandchild', locale: 'en', portal: portal, parent_category: child_category) }

    before do
      create(:article, account: account, portal: portal, author: agent, category: parent_category, status: :published)
      create(:article, account: account, portal: portal, author: agent, category: child_category, status: :published)
      create(:article, account: account, portal: portal, author: agent, category: grandchild_category, status: :published)
      create(:article, account: account, portal: portal, author: agent, category: child_category, status: :draft)
    end

    it 'returns ancestors from root to direct parent' do
      expect(grandchild_category.ancestor_categories).to eq([parent_category, child_category])
    end

    it 'returns descendant category ids' do
      expect(parent_category.descendant_category_ids).to match_array([child_category.id, grandchild_category.id])
    end

    it 'counts published articles in the category tree' do
      expect(parent_category.descendant_published_articles_count).to eq(3)
      expect(child_category.descendant_published_articles_count).to eq(2)
      expect(grandchild_category.descendant_published_articles_count).to eq(1)
    end
  end

  describe 'search' do
    let!(:account) { create(:account) }
    let(:user) { create(:user, account_ids: [account.id], role: :agent) }
    let!(:portal_1) { create(:portal, account_id: account.id, config: { allowed_locales: %w[en es] }) }
    let!(:portal_2) { create(:portal, account_id: account.id, config: { allowed_locales: %w[en es] }) }

    before do
      create(:category, slug: 'category_1', locale: 'en', portal_id: portal_1.id)
      create(:category, slug: 'category_2', locale: 'es', portal_id: portal_1.id)
      create(:category, slug: 'category_3', locale: 'es', portal_id: portal_2.id)
    end

    context 'when no parameters passed' do
      it 'returns all the articles in portal' do
        records = portal_1.categories.search({})
        expect(records.count).to eq(portal_1.categories.count)

        records = portal_2.categories.search({})
        expect(records.count).to eq(portal_2.categories.count)
      end
    end

    context 'when params passed' do
      it 'returns all the categories with all the params filters' do
        params = { locale: 'es' }
        records = portal_2.categories.search(params)
        expect(records.count).to eq(1)

        params = { locale: 'en' }
        records = portal_1.categories.search(params)
        expect(records.count).to eq(1)
      end
    end
  end
end
