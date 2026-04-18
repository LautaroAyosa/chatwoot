class Public::Api::V1::Portals::CategoriesController < Public::Api::V1::Portals::BaseController
  before_action :ensure_custom_domain_request, only: [:show, :index]
  before_action :portal
  before_action :ensure_portal_feature_enabled
  before_action :set_category, only: [:show]
  layout 'portal'

  def index
    @categories = if request.format.html?
                    helpers.public_root_categories(@portal, params[:locale])
                  else
                    @portal.categories.order(position: :asc)
                  end
  end

  def show
    @sub_categories = helpers.public_sub_categories(@category)
    @articles = helpers.category_direct_articles(@category)
    @og_image_url = helpers.set_og_image_url(@portal.name, @category.name)
  end

  private

  def set_category
    @category = @portal.categories.find_by(locale: params[:locale], slug: params[:category_slug])

    Rails.logger.info "Category: not found for slug: #{params[:category_slug]}"
    render_404 && return if @category.blank?
  end
end
