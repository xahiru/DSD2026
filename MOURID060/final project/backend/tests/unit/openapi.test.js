import { openapi } from '../../src/docs/openapi.js';

test('documents every backend path parameter and request schema reference', () => {
  for (const [path, methods] of Object.entries(openapi.paths)) {
    const pathIds = [...path.matchAll(/\{([^}]+)\}/g)].map((match) => match[1]);
    for (const operation of Object.values(methods)) {
      for (const id of pathIds) {
        expect(operation.parameters).toContainEqual(expect.objectContaining({
          name: id, in: 'path', required: true,
        }));
      }
      const schemaRef = operation.requestBody?.content?.['application/json']?.schema?.$ref;
      if (schemaRef) {
        const name = schemaRef.split('/').at(-1);
        expect(openapi.components.schemas[name]).toBeDefined();
      }
    }
  }
  expect(openapi.paths['/auth/register'].post.responses['201']).toBeDefined();
  expect(openapi.paths['/buildings/{id}'].delete.responses['204']).toBeDefined();
  expect(openapi.paths['/auth/logout'].post.responses['200']).toBeUndefined();
  const availabilityParameters = openapi.paths['/rooms/{id}/availability'].get.parameters.map((item) => item.name);
  expect(availabilityParameters).toEqual(['id', 'start_at', 'end_at', 'attendee_count']);
});
