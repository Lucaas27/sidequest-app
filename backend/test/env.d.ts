// Lets tests import the contract as text: `import contract from '../openapi.yaml?raw'`.
declare module '*.yaml?raw' {
  const contents: string;
  export default contents;
}

// Lets tests import a Dart source file as text, to check the mood list against the app.
declare module '*.dart?raw' {
  const contents: string;
  export default contents;
}

declare module '*.toml?raw' {
  const contents: string;
  export default contents;
}

declare module '*.yml?raw' {
  const contents: string;
  export default contents;
}

// Lets tests read a Worker source file as text, to check what it calls.
declare module '*.ts?raw' {
  const contents: string;
  export default contents;
}

// Lets tests read the privacy policy and its public page as text.
declare module '*.md?raw' {
  const contents: string;
  export default contents;
}

declare module '*.html?raw' {
  const contents: string;
  export default contents;
}
