// Lets tests import the contract as text: `import contract from '../openapi.yaml?raw'`.
declare module '*.yaml?raw' {
  const contents: string;
  export default contents;
}
