import Component from '@glimmer/component';
import { action } from '@ember/object';
import { tracked, cached } from '@glimmer/tracking';
import { getPromiseState } from '@warp-drive/ember';
import { service } from '@ember/service';
import { trackedArray, trackedMap } from '@ember/reactive/collections';
import { removeItem } from 'frontend-lpdc/utils/array';
import { on } from '@ember/modifier';
import perform from 'ember-concurrency/helpers/perform';
import { fn } from '@ember/helper';
import TableLoader from './table-loader';
import SidebarContainer from './sidebar-container';
import RemoteUrlEntry from './remote-url-entry';
import { formatDate } from 'ember-intl';
import { JOB_STATUS } from 'frontend-lpdc/models/job';
import { waitForDownload } from 'frontend-lpdc/utils/wait-for-download';
import { STATUS } from 'frontend-lpdc/models/remote-data-object';
import { dropTask, task, timeout, restartableTask } from 'ember-concurrency';
import AuModal from '@appuniversum/ember-appuniversum/components/au-modal';
import AuHeading from '@appuniversum/ember-appuniversum/components/au-heading';
import AuLabel from '@appuniversum/ember-appuniversum/components/au-label';
import AuButton from '@appuniversum/ember-appuniversum/components/au-button';
import AuButtonGroup from '@appuniversum/ember-appuniversum/components/au-button-group';
import AuToolbar from '@appuniversum/ember-appuniversum/components/au-toolbar';
import AuDataTable from '@appuniversum/ember-appuniversum/components/au-data-table';
import AuCheckbox from '@appuniversum/ember-appuniversum/components/au-checkbox';
import AuAlert from '@appuniversum/ember-appuniversum/components/au-alert';
import AuFileCard from '@appuniversum/ember-appuniversum/components/au-file-card';
import AuFileUpload from '@appuniversum/ember-appuniversum/components/au-file-upload';
import AuDatePicker from '@appuniversum/ember-appuniversum/components/au-date-picker';
import PowerSelectMultiple from 'ember-power-select/components/power-select-multiple';
import AuPill from '@appuniversum/ember-appuniversum/components/au-pill';
import AuInput from '@appuniversum/ember-appuniversum/components/au-input';
import AuDataTableThSortableReverseSortIndicated from './au-data-table-th-sortable-reverse-sort-indicated';
import { querySourceDocuments } from 'frontend-lpdc/utils/source-document-query';
import ResolutionModel from 'frontend-lpdc/models/resolution';
import { format } from 'date-fns';
import { EXECUTIVE_ORGANEN } from 'frontend-lpdc/models/governing-body-classification-code';
import { not } from 'ember-truth-helpers';

class LinkSourceDocumentStep extends Component {
  @service currentSession;
  @service store;
  @tracked page = 0;
  @tracked sort = '-generated-by.subject.sessions.started-at';
  @tracked governingBodies = [];
  @tracked selectedGoverningBodies = [];
  @tracked search = '';
  @tracked from;
  @tracked to;
  @tracked selectedIds = [];
  @tracked showSelectedOnly = false;
  @tracked uploadedOnly = false;
  size = 20;
  today = format(new Date(), 'yyyy-MM-dd');

  constructor() {
    super(...arguments);
    this.loadGoverningBodies.perform();
  }

  loadGoverningBodies = task(async () => {
    const governingBodies = await this.store.query('governing-body', {
      'filter[administrative-unit][werkingsgebied][bestuurseenheid][:uri:]':
        this.currentSession.group.uri,
      'filter[:has:has-time-specializations]': true,
      include: 'classification',
      sort: ':no-case:name',
      'page[size]': 1000,
    });
    this.governingBodies = governingBodies.filter(
      (g) => !EXECUTIVE_ORGANEN.includes(g.belongsTo('classification').id()),
    );
  });

  get linkedSourceDocuments() {
    return this.args.selection;
  }

  isLinked = (sourceDocument) => {
    return this.linkedSourceDocuments.has(sourceDocument.id);
  };

  isUploaded = (sourceDocument) => {
    return !(sourceDocument instanceof ResolutionModel);
  };

  sessionDate = (sourceDocument) => {
    const handling = sourceDocument.belongsTo('generatedBy').value();
    const item = handling?.belongsTo('subject').value();
    const session = item?.hasMany('sessions').value()?.[0];
    return session?.startedAt ?? session?.plannedStart;
  };

  get filters() {
    return {
      page: this.page,
      size: this.size,
      search: this.search,
      sort: this.sort,
      governingBodies: this.selectedGoverningBodies,
      from: this.from,
      to: this.to,
      ids: this.showSelectedOnly ? this.selectedIds : undefined,
      administrativeUnitUri: this.currentSession.group.uri,
      uploadedOnly: this.uploadedOnly,
    };
  }

  @cached
  get sourceDocuments() {
    this.args.isProcessingUpload;
    return getPromiseState(querySourceDocuments(this.store, this.filters));
  }

  get visibleSourceDocuments() {
    return [...(this.sourceDocuments.value ?? [])];
  }

  get hasResults() {
    return this.sourceDocuments.value?.length > 0;
  }

  @action
  handleSourceDocumentCheckbox(sourceDocument, checked) {
    if (checked) {
      this.linkedSourceDocuments.set(sourceDocument.id, sourceDocument);
    } else {
      this.linkedSourceDocuments.delete(sourceDocument.id);
    }
  }

  linkSourceDocuments = dropTask(async () => {
    const isLinked = await this.args.onLink([
      ...this.linkedSourceDocuments.values(),
    ]);

    // keep the modal open on failure so the selection isn't lost
    if (isLinked) {
      this.args.onClose(true);
    }
  });

  searchTask = restartableTask(async (searchValue) => {
    await timeout(500);

    this.search = searchValue;
    this.resetPagination();
  });

  resetPagination() {
    this.page = 0;
  }

  @action
  handleGoverningBodiesFilterChange(values) {
    this.selectedGoverningBodies = values;
    this.resetPagination();
  }

  @action
  updateTimeRange(varName, isoDate) {
    if (varName === 'from') {
      this.from = isoDate;
    } else {
      this.to = isoDate;
    }
    this.resetPagination();
  }

  @action
  setUploadedOnly(value) {
    this.uploadedOnly = value;
    this.resetPagination();
  }

  @action
  setShowSelectedOnly(value) {
    this.showSelectedOnly = value;
    if (value) {
      this.selectedIds = [...this.linkedSourceDocuments.keys()];
    }
    this.resetPagination();
  }

  get hasActiveFilters() {
    return (
      Boolean(this.search) ||
      this.selectedGoverningBodies.length > 0 ||
      Boolean(this.from) ||
      Boolean(this.to) ||
      this.uploadedOnly
    );
  }

  @action
  resetFilters() {
    this.search = '';
    this.selectedGoverningBodies = [];
    this.from = null;
    this.to = null;
    this.uploadedOnly = false;
    this.resetPagination();
  }

  get hasSelectionChanged() {
    const originalIds = new Set(
      [...this.args.linkedSourceDocuments].map((doc) => doc.id),
    );
    return (
      originalIds.size !== this.linkedSourceDocuments.size ||
      [...this.linkedSourceDocuments.keys()].some((id) => !originalIds.has(id))
    );
  }

  <template>
    <AuModal
      @modalOpen={{true}}
      @closeModal={{@onClose}}
      @closable={{not this.linkSourceDocuments.isRunning}}
      @padding="none"
      @size="large"
      @title="Relevante brondocumenten koppelen"
      as |Modal|
    >
      <Modal.Body>
        <SidebarContainer @scroll={{true}}>
          <:sidebar>
            <div class="au-o-box au-o-box--small au-o-flow au-o-flow--tiny">
              <div>
                <AuHeading
                  @level="2"
                  @skin="4"
                  class="au-u-margin-bottom-small"
                >Filters</AuHeading>
                <AuLabel for="search-source-documents">Zoek op titel of
                  trefwoord</AuLabel>
                <AuInput
                  @value={{this.search}}
                  @icon="search"
                  @iconAlignment="right"
                  id="search-source-documents"
                  class="au-c-input au-c-input--block"
                  {{on "input" (perform this.searchTask value="target.value")}}
                />
              </div>
              <div>
                <AuLabel for="governing-bodies">Bestuursorgaan</AuLabel>
                <PowerSelectMultiple
                  id="governing-bodies"
                  @searchEnabled={{true}}
                  @options={{this.governingBodies}}
                  @selected={{this.selectedGoverningBodies}}
                  @onChange={{this.handleGoverningBodiesFilterChange}}
                  @searchField="name"
                  as |governingBody|
                >
                  {{governingBody.name}}
                </PowerSelectMultiple>
              </div>
              <AuLabel @inline={{true}}>Periode</AuLabel>
              <div
                class="au-u-flex au-u-flex--vertical-center au-u-flex--spaced-small au-u-margin-bottom-small"
              >
                <AuLabel
                  for="period-from"
                  class="au-u-margin-bottom-none"
                >Van</AuLabel>
                <AuDatePicker
                  @id="period-from"
                  @value={{this.from}}
                  @max={{this.today}}
                  @onChange={{fn this.updateTimeRange "from"}}
                  class="au-u-flex-grow"
                />
              </div>
              <div
                class="au-u-flex au-u-flex--vertical-center au-u-flex--spaced-small"
              >
                <AuLabel
                  for="period-to"
                  class="au-u-margin-bottom-none"
                >Tot</AuLabel>
                <AuDatePicker
                  @id="period-to"
                  @value={{this.to}}
                  @max={{this.today}}
                  @onChange={{fn this.updateTimeRange "to"}}
                />
              </div>
              <div class="au-u-margin-top-small">
                <AuLabel>Toon enkel</AuLabel>
                <AuCheckbox
                  @checked={{this.uploadedOnly}}
                  @onChange={{this.setUploadedOnly}}
                >
                  opgeladen documenten
                </AuCheckbox>
              </div>
            </div>
          </:sidebar>
          <:sidebarFooter>
            {{#if this.hasActiveFilters}}
              <div class="au-u-text-left@medium">
                <AuButton
                  @icon="cross"
                  @skin="secondary"
                  {{on "click" this.resetFilters}}
                >
                  Wis filters
                </AuButton>
              </div>
            {{/if}}
          </:sidebarFooter>
          <:content>
            <AuToolbar @size="medium" as |Group|>
              <Group>
                <AuButtonGroup @inline="true">
                  <AuButton
                    @skin={{if this.showSelectedOnly "secondary" "primary"}}
                    {{on "click" (fn this.setShowSelectedOnly false)}}
                  >Alle documenten</AuButton>
                  <AuButton
                    @skin={{if this.showSelectedOnly "primary" "secondary"}}
                    {{on "click" (fn this.setShowSelectedOnly true)}}
                  >Geselecteerd ({{this.linkedSourceDocuments.size}})</AuButton>
                </AuButtonGroup>
              </Group>
              <Group class="au-u-flex au-u-flex--vertical-center">
                <AuButton
                  @skin="primary"
                  @icon="link"
                  {{on "click" @onAddDocument}}
                >Eigen document toevoegen</AuButton>
              </Group>
            </AuToolbar>
            <AuDataTable
              @content={{this.sourceDocuments.value}}
              @sort={{this.sort}}
              @page={{this.page}}
              @size={{this.size}}
              @showPaginationBoundaryLinks={{true}}
              as |Table|
            >
              <Table.content as |Content|>
                <Content.header>
                  <th>
                  </th>
                  <AuDataTableThSortableReverseSortIndicated
                    @field=":no-case:title"
                    @currentSorting={{this.sort}}
                    @label="Documenttitel"
                  />
                  <AuDataTableThSortableReverseSortIndicated
                    @field="generated-by.subject.sessions.started-at"
                    @currentSorting={{this.sort}}
                    @label="Zittingsdatum"
                  />
                  <AuDataTableThSortableReverseSortIndicated
                    @field=":no-case:passed-by.is-time-specialization-of.name"
                    @currentSorting={{this.sort}}
                    @label="Bestuursorgaan"
                  />
                  <th>
                    Besluittype
                  </th>
                  <th>
                    Bekijk
                  </th>
                </Content.header>

                {{#if this.sourceDocuments.isPending}}
                  <TableLoader />
                {{else if this.sourceDocuments.isError}}
                  <tr>
                    <td colspan="100%" class="au-c-data-table__message">
                      <AuAlert
                        @title="Er ging iets fout bij het opvragen van de brondocumenten."
                        @icon="info-circle"
                        @skin="error"
                        @size="small"
                        class="au-u-margin-bottom-none"
                      />
                    </td>
                  </tr>
                {{else if this.hasResults}}
                  <Content.body as |sourceDocument|>
                    <td>
                      <AuCheckbox
                        @checked={{this.isLinked sourceDocument}}
                        @onChange={{fn
                          this.handleSourceDocumentCheckbox
                          sourceDocument
                        }}
                      />
                    </td>
                    <td class="au-u-word-break">
                      {{sourceDocument.title}}
                      {{#if (this.isUploaded sourceDocument)}}
                        <AuPill @skin="link">
                          Opgeladen document
                        </AuPill>
                      {{/if}}
                    </td>
                    <td>
                      {{formatDate (this.sessionDate sourceDocument)}}
                    </td>
                    <td>
                      {{sourceDocument.passedBy.isTimeSpecializationOf.name}}
                    </td>
                    <td>
                      <div
                        class="au-u-flex au-u-flex--wrap au-u-flex--spaced-tiny"
                      >
                        {{#each sourceDocument.types as |besluitType|}}
                          <AuPill>{{besluitType.label}}</AuPill>
                        {{/each}}
                      </div>
                    </td>
                    <td>
                      <AuButton @skin="link" @icon="eye">Bekijk</AuButton>
                    </td>
                  </Content.body>
                {{/if}}
                <tr>
                  <td colspan="100%" class="au-u-text-center">
                    Staat het gezochte document niet in de lijst?
                    <AuButton @skin="link" {{on "click" @onAddDocument}}>Voeg je
                      eigen URL of document toe</AuButton>
                  </td>
                </tr>
              </Table.content>
            </AuDataTable>
          </:content>
        </SidebarContainer>
      </Modal.Body>
      <Modal.Footer>
        <AuButtonGroup class="au-u-flex--row-reverse">
          <AuButton
            @disabled={{not this.hasSelectionChanged}}
            @loading={{this.linkSourceDocuments.isRunning}}
            @loadingMessage="Aan het koppelen"
            {{on "click" (perform this.linkSourceDocuments)}}
          >
            Koppelen
          </AuButton>
          <AuButton
            @skin="secondary"
            @disabled={{this.linkSourceDocuments.isRunning}}
            {{on "click" @onClose}}
          >
            Annuleren
          </AuButton>
        </AuButtonGroup>
      </Modal.Footer>
    </AuModal>
  </template>
}

class UploadSourceDocumentStep extends Component {
  @tracked isUploadingFiles = false;
  @tracked remoteUrls = [];
  @tracked remoteUrlsHaveErrors = false;
  @tracked uploadedFiles = trackedArray([]);
  @service store;
  @service toaster;
  @service currentSession;

  @action
  async uploadFile({ fileId }) {
    const file = await this.store.findRecord('file', fileId);
    this.uploadedFiles.push(file);
  }

  @action
  handleRemoteUrlChange({ urls, hasErrors }) {
    this.remoteUrls = urls;
    this.remoteUrlsHaveErrors = hasErrors;
  }

  get isSaveDisabled() {
    return (
      this.isUploadingFiles ||
      this.remoteUrlsHaveErrors ||
      (this.remoteUrls.length < 1 && this.uploadedFiles.length < 1)
    );
  }

  @action
  handleQueueUpdate(queueInfo) {
    this.isUploadingFiles = !queueInfo.isQueueEmpty;
  }

  @action
  async deleteFile(file) {
    await file.destroyRecord();
    removeItem(this.uploadedFiles, file);
  }

  get isBusy() {
    return this.isUploadingFiles || this.saveSourceDocument.isRunning;
  }

  get isClosable() {
    return !this.isBusy;
  }

  get loadingMessage() {
    return this.remoteUrls.length > 0
      ? "URL's aan het ophalen"
      : 'Aan het toevoegen';
  }

  // Not cancelled by closing the modal: the modal can't be closed while this is running
  saveSourceDocument = dropTask(async () => {
    // Send this.uploadedFiles and this.remoteUrls to the backend, start the processing job
    const now = new Date();

    const remoteUrls = await Promise.all(
      this.remoteUrls.map((url) =>
        this.store
          .createRecord('remote-data-object', {
            source: url,
            status: STATUS.READY,
            created: now,
            modified: now,
            creator: this.currentSession.group.uri,
          })
          .save(),
      ),
    );
    const results = await Promise.allSettled(remoteUrls.map(waitForDownload));
    const failed = remoteUrls.filter(
      (_, i) => results[i].status === 'rejected',
    );

    if (failed.length) {
      this.toaster.error(
        "niet alle URL's konden worden opgehaald. Controleer de gemarkeerde URL's.",
        'Download mislukt',
      );
      return; // don't start a job with missing files, the user can fix the urls
    }

    const downloadedFiles = results.map((result) => result.value);
    const files = [...this.uploadedFiles, ...downloadedFiles];
    const scheduledJob = this.store.createRecord('job', {
      status: JOB_STATUS.SCHEDULED, // TODO: which status, ticket mentions busy?
      operation:
        'http://lblod.data.gift/id/jobs/concept/JobOperation/convertDocumentToHtml',
      creator: this.currentSession.group.uri, // TODO: store the user or the bestuurseenheid as the creator of the job
      created: now,
      modified: now,
    });
    await scheduledJob.save();

    // Create a sourceDocument object for each file/url, a downloaded file only has a generated name so use the url as title
    const sourceDocuments = [
      ...this.uploadedFiles.map((file) => ({ title: file.filename, file })),
      ...remoteUrls.map((remoteDataObject, i) => ({
        title: remoteDataObject.source,
        file: downloadedFiles[i],
      })),
    ];
    const createdSourceDocuments = await Promise.all(
      sourceDocuments.map((sourceDocument) =>
        this.store.createRecord('source-document', sourceDocument).save(),
      ),
    );
    const inputContainer = this.store.createRecord('data-container', {
      files,
    });
    await inputContainer.save();

    const task = this.store.createRecord('task', {
      status: JOB_STATUS.SCHEDULED,
      operation:
        'http://lblod.data.gift/id/jobs/concept/TaskOperation/documentToHtml',
      index: '0',
      created: now,
      modified: now,
      job: scheduledJob,
      inputContainers: [inputContainer],
    });
    await task.save();

    // clear the files that are used for the job so unused ones get cleaned up from the server
    this.uploadedFiles = trackedArray([]);

    this.args.onSaved(scheduledJob, createdSourceDocuments); // returns to the overview and polls the job
  });

  // Cleanup any files that are not used
  willDestroy() {
    super.willDestroy();
    // whatever is still in the list was never confirmed → not used → delete
    for (const file of this.uploadedFiles) {
      file.destroyRecord().catch(() => {
        // best-effort cleanup; the modal is gone, nothing to show
      });
    }
  }
  <template>
    <AuModal
      @modalOpen={{true}}
      @closeModal={{@onClose}}
      @closable={{this.isClosable}}
      @padding="none"
      @size="large"
      @title="Voeg document(en) toe"
      as |Modal|
    >
      <Modal.Body>
        <div class="au-o-box--small">
          <AuButton
            @skin="link"
            @icon="arrow-left"
            @disabled={{this.isBusy}}
            {{on "click" @onBack}}
          >terug naar Relevante brondocumenten koppelen</AuButton>

          <div
            class="au-o-layout au-o-layout--small au-o-flow au-u-padding-top"
          >
            <div>
              <AuLabel for="source-document-url">
                Voeg links naar documenten toe
              </AuLabel>
              <RemoteUrlEntry
                id="source-document-url"
                @onChange={{this.handleRemoteUrlChange}}
              />
            </div>

            <div>
              <AuLabel for="source-document-attachment">
                Voeg document(en) toe (*.docx, *.pdf, *.odt)
              </AuLabel>
              {{#each this.uploadedFiles as |file|}}
                <AuFileCard
                  class="au-u-margin-bottom-small"
                  @filename={{file.filename}}
                  @fileSize={{file.humanReadableSize}}
                  @onDelete={{fn this.deleteFile file}}
                />
              {{/each}}
              <AuFileUpload
                id="source-document-attachment"
                @accept=".docx,.pdf,.odt"
                @maxFileSizeMB={{1024}}
                @multiple={{true}}
                @onUpload={{this.uploadFile}}
                @onQueueUpdate={{this.handleQueueUpdate}}
              />
            </div>
          </div>
        </div>
      </Modal.Body>
      <Modal.Footer>
        <AuButtonGroup class="au-u-flex--row-reverse">
          <AuButton
            {{on "click" (perform this.saveSourceDocument)}}
            @disabled={{this.isSaveDisabled}}
            @loading={{this.saveSourceDocument.isRunning}}
            @loadingMessage={{this.loadingMessage}}
          >
            Toevoegen
          </AuButton>
          <AuButton
            @skin="secondary"
            @disabled={{this.isBusy}}
            {{on "click" @onClose}}
          >
            Annuleren
          </AuButton>
        </AuButtonGroup>
      </Modal.Footer>
    </AuModal>
  </template>
}

export default class SourceDocumentLinkingModalComponent extends Component {
  @tracked isAddingDocument = false;
  @service toaster;

  get publicService() {
    return this.args.data.publicService;
  }

  get linkedSourceDocuments() {
    return this.publicService.hasMany('sourceDocuments').value();
  }

  selection = trackedMap(
    [...this.linkedSourceDocuments].map((sourceDocument) => [
      sourceDocument.id,
      sourceDocument,
    ]),
  );

  @action
  showAddDocument() {
    this.isAddingDocument = true;
  }

  @action
  showLinkSourceDocuments() {
    this.isAddingDocument = false;
  }

  @action
  handleDocumentAdded(job, sourceDocuments) {
    this.pollJob.perform(job, sourceDocuments);
    this.showLinkSourceDocuments();
  }

  @action
  async saveLinkedSourceDocuments(sourceDocuments) {
    const previousSourceDocuments = [...this.linkedSourceDocuments];
    this.publicService.sourceDocuments = sourceDocuments;

    try {
      await this.publicService.save();
      return true;
    } catch {
      // restore the previous links as fallback
      this.publicService.sourceDocuments = previousSourceDocuments;
      this.toaster.error(
        'De documenten konden niet gekoppeld worden, gelieve opnieuw te proberen',
        'Koppelen mislukt',
      );
      return false;
    }
  }

  pollJob = task(async (job, sourceDocuments) => {
    const loadingToast = this.toaster.loading(
      'Het brondocument wordt verwerkt. Dit kan even duren.',
      'Brondocument(en) upload',
    );

    try {
      do {
        await timeout(1000);
        await job.reload();
      } while (
        job.status === JOB_STATUS.BUSY ||
        job.status === JOB_STATUS.SCHEDULED
      );

      // Uploads are only linked when the user saves, select the succesful uploads
      await Promise.all(sourceDocuments.map((doc) => doc.reload()));
      const succesfulUploads = sourceDocuments.filter(
        (doc) => doc.extractedHtml,
      );
      const failedUploads = sourceDocuments.filter((doc) => !doc.extractedHtml);
      succesfulUploads.forEach((doc) => this.selection.set(doc.id, doc));

      const titles = (docs) => docs.map((doc) => doc.title).join(', ');
      if (succesfulUploads.length) {
        this.toaster.success(
          `Volgende documenten zijn verwerkt en geselecteerd in de tabel: ${titles(succesfulUploads)}..`,
          'Brondocument(en) upload',
          { timeOut: 5000 },
        );
      }
      if (failedUploads.length) {
        this.toaster.error(
          `Volgende documenten konden niet verwerkt worden: ${titles(failedUploads)}. Controleer of de link of het bestand naar een geldig document verwijst en probeer opnieuw.`,
          'Brondocument(en) upload',
        );
      }
    } finally {
      this.toaster.close(loadingToast);
    }
  });

  <template>
    {{#if this.isAddingDocument}}
      <UploadSourceDocumentStep
        @onBack={{this.showLinkSourceDocuments}}
        @onSaved={{this.handleDocumentAdded}}
        @onClose={{@close}}
      />
    {{else}}
      <LinkSourceDocumentStep
        @linkedSourceDocuments={{this.linkedSourceDocuments}}
        @selection={{this.selection}}
        @isProcessingUpload={{this.pollJob.isRunning}}
        @onLink={{this.saveLinkedSourceDocuments}}
        @onAddDocument={{this.showAddDocument}}
        @onClose={{@close}}
      />
    {{/if}}
  </template>
}
