import {
  flattenCategoryTree,
  getCategoryPathLabel,
  getSelectableParentCategories,
} from '../categoryHierarchyHelper';

const categories = [
  { id: 2, name: 'A1', position: 1, parent_category_id: 1 },
  { id: 1, name: 'Bambu Lab', position: 1, parent_category_id: null },
  { id: 3, name: 'Troubleshooting', position: 1, parent_category_id: 2 },
  { id: 4, name: 'X1', position: 2, parent_category_id: 1 },
];

describe('#categoryHierarchyHelper', () => {
  it('flattens categories in tree order with full path labels', () => {
    const treeItems = flattenCategoryTree(categories);

    expect(treeItems.map(category => category.pathLabel)).toEqual([
      'Bambu Lab',
      'Bambu Lab / A1',
      'Bambu Lab / A1 / Troubleshooting',
      'Bambu Lab / X1',
    ]);
    expect(treeItems.map(category => category.depth)).toEqual([0, 1, 2, 1]);
  });

  it('excludes the selected category and descendants from parent options', () => {
    const selectableCategories = getSelectableParentCategories(categories, 2);

    expect(selectableCategories.map(category => category.id)).toEqual([1, 4]);
  });

  it('returns the full category path for an existing category', () => {
    expect(getCategoryPathLabel(categories[2], categories)).toEqual(
      'Bambu Lab / A1 / Troubleshooting'
    );
  });
});
