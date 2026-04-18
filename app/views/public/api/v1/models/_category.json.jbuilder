json.name category.name
json.slug category.slug
json.locale category.locale
json.description category.description
json.position category.position
json.parent_category_id category.parent_category_id
json.children_count category.sub_categories.size

json.meta do
  json.articles_count category.articles.published.size
  json.descendant_articles_count category.descendant_published_articles_count
end
