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
  administrativeUnitUri,
  uploadedOnly = false,
}) {
  const query = {
    'page[number]': page,
    'page[size]': size,
  };

  if (administrativeUnitUri) {
    // Filter on governingBodies in the same werkingsgebied as the logged in user AND show their own uploads
    query[
      'filter[:or:][passed-by][is-time-specialization-of][administrative-unit][werkingsgebied][bestuurseenheid][:uri:]'
    ] = administrativeUnitUri;
    query['filter[:or:][:has:file]'] = true;
  }

  // Hide own uploads that have no extracted html (still processing or failed to convert), resolutions never have a file.
  // A separately named :or: group is combined with the group above using AND.
  query['filter[:or:converted:][:has-no:file]'] = true;
  query['filter[:or:converted:][:has:extracted-html]'] = true;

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
