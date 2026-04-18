require 'rails_helper'

RSpec.describe 'Public Categories API', type: :request do
  let!(:account) { create(:account) }
  let!(:portal) { create(:portal, slug: 'test-portal', custom_domain: 'www.example.com') }

  before do
    create(:category, slug: 'test-category-1', portal_id: portal.id, account_id: account.id)
    create(:category, slug: 'test-category-2', portal_id: portal.id, account_id: account.id)
    create(:category, slug: 'test-category-3', portal_id: portal.id, account_id: account.id)
  end

  describe 'GET /public/api/v1/portals/:portal_slug/categories' do
    it 'Fetch all categories in the portal' do
      category = portal.categories.first

      get "/hc/#{portal.slug}/#{category.locale}/categories"

      expect(response).to have_http_status(:success)
    end
  end

  describe 'GET /public/api/v1/portals/:portal_slug/categories/:slug' do
    it 'Fetch category with the slug' do
      category = portal.categories.first

      get "/hc/#{portal.slug}/#{category.locale}/categories/#{category.slug}"

      expect(response).to have_http_status(:success)
    end

    it 'shows subcategories before direct articles for parent categories' do
      agent = create(:user, account: account, role: :agent)
      parent_category = create(:category, name: 'Bambu Lab', slug: 'bambu-lab', locale: 'en', portal: portal, account: account)
      child_category = create(:category, name: 'A1 Troubleshooting', slug: 'a1-troubleshooting', locale: 'en',
                                         portal: portal, account: account, parent_category: parent_category)
      direct_article = create(:article, title: 'A1 setup', category: parent_category, portal: portal, account: account, author: agent,
                                        status: :published)
      child_article = create(:article, title: 'Heatbed not heating', category: child_category, portal: portal, account: account,
                                       author: agent, status: :published)

      get "/hc/#{portal.slug}/en/categories/#{parent_category.slug}"

      expect(response).to have_http_status(:success)
      expect(response.body).to include(child_category.name)
      expect(response.body).to include(direct_article.title)
      expect(response.body).to include(child_article.title)
      expect(response.body.index(child_category.name)).to be < response.body.index(direct_article.title)
    end
  end
end
