const normalizeId = id => {
  if (id === null || id === undefined || id === '') return null;
  return Number(id);
};

export const getCategoryParentId = category => {
  return normalizeId(
    category?.parent_category_id ??
      category?.parentCategoryId ??
      category?.parent_category?.id ??
      category?.parentCategory?.id
  );
};

const sortCategoriesByPosition = categories => {
  return [...(categories || [])].sort((a, b) => {
    const positionDiff = (a.position ?? Infinity) - (b.position ?? Infinity);
    if (positionDiff !== 0) return positionDiff;

    return (a.name || '').localeCompare(b.name || '');
  });
};

const getEffectiveParentId = (category, categoryIds) => {
  const parentId = getCategoryParentId(category);
  return categoryIds.has(parentId) ? parentId : null;
};

export const buildCategoryTree = categories => {
  const categoryIds = new Set(
    (categories || []).map(category => normalizeId(category.id))
  );

  const buildNodes = (
    parentId = null,
    depth = 0,
    parentPath = [],
    visitedIds = new Set()
  ) => {
    return sortCategoriesByPosition(
      (categories || []).filter(
        category => getEffectiveParentId(category, categoryIds) === parentId
      )
    )
      .map(category => {
        const categoryId = normalizeId(category.id);
        if (visitedIds.has(categoryId)) return null;

        const path = [...parentPath, category.name].filter(Boolean);
        const nextVisitedIds = new Set(visitedIds);
        nextVisitedIds.add(categoryId);

        return {
          ...category,
          depth,
          path,
          pathLabel: path.join(' / '),
          children: buildNodes(categoryId, depth + 1, path, nextVisitedIds),
        };
      })
      .filter(Boolean);
  };

  return buildNodes();
};

export const flattenCategoryTree = categories => {
  const flattenNodes = nodes =>
    nodes.flatMap(node => [node, ...flattenNodes(node.children || [])]);

  return flattenNodes(buildCategoryTree(categories));
};

export const getDescendantCategoryIds = (categories, categoryId) => {
  const normalizedCategoryId = normalizeId(categoryId);
  const descendantIds = new Set();

  const collectDescendants = parentId => {
    (categories || []).forEach(category => {
      const currentCategoryId = normalizeId(category.id);
      if (
        getCategoryParentId(category) !== parentId ||
        descendantIds.has(currentCategoryId)
      ) {
        return;
      }

      descendantIds.add(currentCategoryId);
      collectDescendants(currentCategoryId);
    });
  };

  collectDescendants(normalizedCategoryId);
  return descendantIds;
};

export const getSelectableParentCategories = (
  categories,
  selectedCategoryId
) => {
  const excludedIds = new Set();
  const normalizedSelectedCategoryId = normalizeId(selectedCategoryId);

  if (normalizedSelectedCategoryId !== null) {
    excludedIds.add(normalizedSelectedCategoryId);
    getDescendantCategoryIds(categories, normalizedSelectedCategoryId).forEach(
      id => excludedIds.add(id)
    );
  }

  return flattenCategoryTree(categories).filter(
    category => !excludedIds.has(normalizeId(category.id))
  );
};

export const getCategoryPathLabel = (category, categories) => {
  const categoryId = normalizeId(category?.id);
  const categoryNode = flattenCategoryTree(categories).find(
    node => normalizeId(node.id) === categoryId
  );

  return categoryNode?.pathLabel || category?.name || '';
};
