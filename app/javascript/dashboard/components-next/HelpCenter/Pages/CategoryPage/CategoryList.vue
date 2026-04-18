<script setup>
import { computed } from 'vue';
import CategoryCard from 'dashboard/components-next/HelpCenter/CategoryCard/CategoryCard.vue';
import { flattenCategoryTree } from 'dashboard/helper/categoryHierarchyHelper';

const props = defineProps({
  categories: {
    type: Array,
    required: true,
  },
});

const emit = defineEmits(['click', 'action']);

const categoryTreeItems = computed(() => flattenCategoryTree(props.categories));

const handleClick = slug => {
  emit('click', slug);
};

const handleAction = ({ action, value, id }, category) => {
  emit('action', { action, value, id, category });
};

const getArticlesCount = category => {
  return (
    category.meta?.descendant_articles_count ||
    category.meta?.articles_count ||
    0
  );
};
</script>

<template>
  <ul role="tree" class="flex flex-col w-full h-full gap-4">
    <li
      v-for="element in categoryTreeItems"
      :key="element.id"
      role="treeitem"
      class="list-none"
      :style="{ paddingInlineStart: `${element.depth * 24}px` }"
    >
      <CategoryCard
        :id="element.id"
        :title="element.name"
        :icon="element.icon"
        :description="element.description"
        :articles-count="getArticlesCount(element)"
        :slug="element.slug"
        @click="handleClick(element.slug)"
        @action="handleAction($event, element)"
      />
    </li>
  </ul>
</template>
