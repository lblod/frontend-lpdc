import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import ResolutionModel from 'frontend-lpdc/models/resolution';

export default class SourceDocumentsDetailComponent extends Component {
  @tracked selectedSourceDocument;

  get selected() {
    const sourceDocuments = this.args.sourceDocuments ?? [];
    return sourceDocuments.includes(this.selectedSourceDocument)
      ? this.selectedSourceDocument
      : sourceDocuments[0];
  }

  @action
  selectSourceDocument(sourceDocument) {
    this.selectedSourceDocument = sourceDocument;
  }

  get isResolution() {
    return this.selected instanceof ResolutionModel;
  }

  get resolutionValue() {
    return this.selected.value?.trim();
  }

  get resolutionMotivation() {
    return this.selected.motivation?.trim();
  }
}
