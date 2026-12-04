function startOfDay(isoDate) {
  return new Date(`${isoDate}T00:00:00`).toISOString();
}

function endOfDay(isoDate) {
  return new Date(`${isoDate}T23:59:59.999`).toISOString();
}

export function buildSourceDocumentQuery({
  page,
  size,
  search,
  sort,
  governingBodies = [],
  from,
  to,
  ids,
  uploadedOnly = false,
}) {
  const query = {
    'page[number]': page,
    'page[size]': size,
  };

  if (ids) {
    query['filter[:id:]'] = ids.join(',');
  }

  if (search) {
    query['filter[title]'] = search;
  }

  if (sort) {
    query.sort = sort;
  }

  if (governingBodies.length) {
    query['filter[passed-by][is-time-specialization-of][:id:]'] =
      governingBodies.map((governingBody) => governingBody.id).join(',');
  }

  // Only own uploads have a file, resolutions never do
  if (uploadedOnly) {
    query['filter[:has:file]'] = true;
  }

  if (from) {
    query['filter[generated-by][subject][sessions][:gte:started-at]'] =
      startOfDay(from);
  }

  if (to) {
    query['filter[generated-by][subject][sessions][:lte:started-at]'] =
      endOfDay(to);
  }

  return query;
}

export async function querySourceDocuments(store, filters) {
  if (filters.ids?.length === 0) {
    const documents = [];
    documents.meta = { count: 0 };
    return documents;
  }

  return store.query('source-document', {
    ...buildSourceDocumentQuery(filters),
    include:
      'passed-by.is-time-specialization-of,generated-by.subject.sessions,types',
  });
}

// Used for the (de)select all checkbox, limit field to title
export async function queryAllMatchingSourceDocuments(store, filters) {
  if (filters.ids?.length === 0) {
    return [];
  }

  const documents = await store.query('source-document', {
    ...buildSourceDocumentQuery({
      ...filters,
      page: 0,
      size: 1000,
      sort: undefined,
    }),
    'fields[resolutions]': 'title',
    'fields[source-documents]': 'title',
  });

  return [...documents];
}
