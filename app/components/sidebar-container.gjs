import { eq } from 'ember-truth-helpers';
<template>
  <div
    class="au-c-sidebar-container
      {{if @reverse 'au-c-sidebar-container--reverse'}}
      {{if @collapsed 'au-c-sidebar-container--collapsed'}}
      {{if @hidden 'au-c-sidebar-container--hidden'}}
      {{if (eq @size 'medium') 'au-c-sidebar-container--medium'}}
      {{if (eq @size 'large') 'au-c-sidebar-container--large'}}"
    ...attributes
  >
    <div class="au-c-sidebar-container__sidebar">
      <div class="au-c-sidebar">
        <div class="au-c-sidebar__content">
          {{yield to="sidebar"}}
        </div>
        {{#if (has-block "sidebarFooter")}}
          <div class="au-o-box au-o-box--small">
            {{yield to="sidebarFooter"}}
          </div>
        {{/if}}
      </div>
    </div>

    <div class="au-c-sidebar-container__content">
      <div
        class="au-c-body-container {{if @scroll 'au-c-body-container--scroll'}}"
      >
        {{yield to="content"}}
      </div>
    </div>
  </div>
</template>
