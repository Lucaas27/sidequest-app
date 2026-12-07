import contractText from '../../openapi.yaml?raw';

// openapi.yaml is written in JSON syntax (valid YAML), so no YAML parser is
// needed. The validator below covers the JSON Schema keywords the contract
// uses. It is deliberately small: add a keyword here when the contract needs
// one, not a general-purpose validator.

type Schema = Record<string, unknown>;

interface Contract {
  components: { schemas: Record<string, Schema> };
}

const contract = JSON.parse(contractText) as Contract;

export function schemaNamed(name: string): Schema {
  const schema = contract.components.schemas[name];
  if (!schema) throw new Error(`No schema named ${name} in openapi.yaml`);
  return schema;
}

export function validateAgainstContract(name: string, value: unknown): string[] {
  return validate(schemaNamed(name), value, '$');
}

function resolve(schema: Schema): Schema {
  const ref = schema['$ref'];
  if (typeof ref !== 'string') return schema;
  const prefix = '#/components/schemas/';
  if (!ref.startsWith(prefix)) throw new Error(`Unsupported $ref ${ref}`);
  return schemaNamed(ref.slice(prefix.length));
}

function typeMatches(type: string, value: unknown): boolean {
  switch (type) {
    case 'null':
      return value === null;
    case 'array':
      return Array.isArray(value);
    case 'object':
      return typeof value === 'object' && value !== null && !Array.isArray(value);
    case 'integer':
      return typeof value === 'number' && Number.isInteger(value);
    case 'number':
      return typeof value === 'number' && Number.isFinite(value);
    case 'string':
      return typeof value === 'string';
    case 'boolean':
      return typeof value === 'boolean';
    default:
      throw new Error(`Unsupported type ${type}`);
  }
}

// Properties a schema allows, including those declared by allOf members.
function allowedKeys(schema: Schema): Set<string> {
  const keys = new Set<string>(Object.keys((schema['properties'] as Record<string, unknown>) ?? {}));
  const allOf = (schema['allOf'] as Schema[] | undefined) ?? [];
  for (const part of allOf) {
    for (const key of allowedKeys(resolve(part))) keys.add(key);
  }
  return keys;
}

export function validate(input: Schema, value: unknown, path: string, openWorld = false): string[] {
  const schema = resolve(input);
  const errors: string[] = [];

  // allOf members each see only part of the object, so their own
  // additionalProperties must not reject the other part's keys. The whole
  // schema's allowed keys are checked once, below.
  const allOf = schema['allOf'] as Schema[] | undefined;
  if (allOf) {
    for (const part of allOf) errors.push(...validate(part, value, path, true));
  }

  const oneOf = schema['oneOf'] as Schema[] | undefined;
  if (oneOf) {
    const passing = oneOf.filter((option) => validate(option, value, path).length === 0);
    if (passing.length !== 1) errors.push(`${path} must match exactly one option (matched ${passing.length})`);
  }

  if (schema['type'] !== undefined) {
    const types = Array.isArray(schema['type']) ? (schema['type'] as string[]) : [schema['type'] as string];
    if (!types.some((type) => typeMatches(type, value))) {
      errors.push(`${path} must be ${types.join(' or ')}`);
      return errors;
    }
  }

  if (schema['enum'] !== undefined && !(schema['enum'] as unknown[]).includes(value)) {
    errors.push(`${path} must be one of ${(schema['enum'] as unknown[]).join(', ')}`);
  }

  if (typeof value === 'number') {
    if (typeof schema['minimum'] === 'number' && value < schema['minimum']) errors.push(`${path} must be >= ${schema['minimum']}`);
    if (typeof schema['maximum'] === 'number' && value > schema['maximum']) errors.push(`${path} must be <= ${schema['maximum']}`);
  }

  if (typeof value === 'string') {
    if (typeof schema['minLength'] === 'number' && value.length < schema['minLength']) errors.push(`${path} must be at least ${schema['minLength']} characters`);
    if (typeof schema['maxLength'] === 'number' && value.length > schema['maxLength']) errors.push(`${path} must be at most ${schema['maxLength']} characters`);
    if (typeof schema['pattern'] === 'string' && !new RegExp(schema['pattern']).test(value)) errors.push(`${path} does not match ${schema['pattern']}`);
  }

  if (Array.isArray(value) && schema['items'] !== undefined) {
    value.forEach((item, index) => errors.push(...validate(schema['items'] as Schema, item, `${path}[${index}]`)));
  }

  if (typeof value === 'object' && value !== null && !Array.isArray(value)) {
    const record = value as Record<string, unknown>;
    const properties = (schema['properties'] as Record<string, Schema> | undefined) ?? {};
    const required = (schema['required'] as string[] | undefined) ?? [];
    const additional = schema['additionalProperties'];
    const allowed = allowedKeys(schema);

    for (const key of required) {
      if (!(key in record)) errors.push(`${path}.${key} is required`);
    }

    for (const [key, child] of Object.entries(record)) {
      if (properties[key] !== undefined) {
        errors.push(...validate(properties[key], child, `${path}.${key}`));
      } else if (additional === false) {
        if (!openWorld && !allowed.has(key)) errors.push(`${path}.${key} is not allowed`);
      } else if (typeof additional === 'object' && additional !== null) {
        errors.push(...validate(additional as Schema, child, `${path}.${key}`));
      }
    }
  }

  return errors;
}
