import { module, test } from 'qunit';
import { setupTest } from 'ember-qunit';
import { ALLOWED_FIELDS } from 'frontend-lpdc/serializers/public-service';

module('Unit | Serializer | public service', function (hooks) {
  setupTest(hooks);

  test('it only serializes the allowed fields', function (assert) {
    let store = this.owner.lookup('service:store');
    store.push({
      data: {
        id: '1',
        type: 'public-service',
        attributes: {
          name: [
            { content: 'foo', language: 'en' },
            { content: 'bar', language: 'nl' },
          ],
          uri: 'http://foo.bar/1234',
        },
        relationships: {
          concept: { data: { id: '1', type: 'conceptual-public-service' } },
          status: { data: { id: '1', type: 'concept' } },
          sourceDocuments: {
            data: [
              { id: '1', type: 'source-document' },
              { id: '2', type: 'resolution' },
            ],
          },
        },
      },
      included: [
        { id: '1', type: 'source-document' },
        { id: '2', type: 'resolution' },
      ],
    });

    let record = store.peekRecord('public-service', '1');
    record.dateModified = new Date();

    let serializedRecord = record.serialize();
    let serializedAttributeNames = Object.keys(
      serializedRecord.data.attributes ?? {},
    );
    let serializedRelationshipNames = Object.keys(
      serializedRecord.data.relationships ?? {},
    );

    for (let attribute of serializedAttributeNames) {
      assert.true(
        ALLOWED_FIELDS.includes(attribute),
        'The attribute is allowed to be serialized',
      );
    }

    for (let relationship of serializedRelationshipNames) {
      assert.true(
        ALLOWED_FIELDS.includes(relationship),
        'The relationship is allowed to be serialized',
      );
    }

    assert.deepEqual(
      serializedRecord.data.relationships['source-documents'].data,
      [
        { id: '1', type: 'source-documents' },
        { id: '2', type: 'resolutions' },
      ],
      'The linked source documents are serialized with their own type',
    );
  });
});
