# macaca-datahub Standalone

A standalone, self-contained runner for [Macaca DataHub](https://github.com/macacajs/macaca-datahub) — a continuous mock data provider and API management server for frontend development and testing.

This project exists to decouple DataHub from frontend projects that may be running on newer versions of Node.js, where direct integration breaks due to native dependency incompatibilities.

---

## What Is Macaca DataHub?

> Credit and full documentation: [macacajs/macaca-datahub](https://github.com/macacajs/macaca-datahub)

**Macaca DataHub** is an open-source mock server and data management platform built for the full software development lifecycle. It lets you:

- 🗂️ **Manage mock API responses** grouped by route and scenario ("scene")
- 🔀 **Switch between scenarios** instantly — e.g. toggle between `success`, `empty`, `error` responses
- 📄 **Auto-generate API documentation** from your mock data definitions
- 📸 **Snapshot real responses** for use as test fixtures
- 🔗 **Proxy to real APIs** when needed, falling back to mocks otherwise
- 🤝 **Integrate with test automation** (Macaca E2E, Jest, etc.) to switch scenes programmatically

Mock data is stored as plain JSON files on disk, making it version-controllable alongside your project.

---

## Use Cases

| Scenario                                   | How DataHub Helps                                                                       |
| ------------------------------------------ | --------------------------------------------------------------------------------------- |
| **Frontend development without a backend** | Serve mock API responses locally so the UI can be built independently                   |
| **Multi-state UI testing**                 | Define `success`, `loading`, `empty`, `error` scenes per endpoint and switch on the fly |
| **Decoupling from a shared frontend repo** | Run DataHub as its own service rather than embedding it in a monorepo                   |
| **Team-shared mock server**                | Run via Docker with a shared `datahub-data/` folder synced through git                  |
| **Automated testing**                      | Programmatically switch scenes per test case via the DataHub API                        |

---

## Why This Standalone Repo?

The original `macaca-datahub` package was last actively maintained around 2018–2022. It has a hard dependency on `sqlite3`, which is a **native Node.js addon** that requires compiled binaries specific to your Node.js ABI version.

### The Problem

`sqlite3`'s prebuilt binaries do not include support for **Node.js 18+** (ABI v108+) or **Node.js 22** (ABI v127). Installing it inside a modern frontend project (which may enforce a newer Node version) results in this runtime error:

```
Error: Could not locate the bindings file. Tried:
  → node_modules/sqlite3/compiled/22.22.2/win32/x64/node_sqlite3.node
  → ...
```

This happens because `sqlite3` ships prebuilt binaries for specific Node ABIs, and Node 22's ABI (`v127`) is not among them.

### The Solution

This repo isolates DataHub as its own project and uses two mechanisms to make it work cleanly:

#### 1. `pnpm.executionEnv.nodeVersion` — no manual Node switching required

[`package.json`](./package.json) declares:

```json
"pnpm": {
  "executionEnv": {
    "nodeVersion": "18.20.4"
  }
}
```

pnpm automatically downloads and uses Node 18 when running scripts in this project. Your global Node version (e.g. v22) is untouched. No `nvm use`, no shell profiles — it just works.

#### 2. `pnpm approve-builds` — compile `sqlite3` natively for Node 18

pnpm 10+ blocks build scripts by default for security. After install, you must approve `sqlite3` (and `es5-ext`) to compile their native bindings:

```bash
pnpm approve-builds
# Select: es5-ext, sqlite3
# Approve: y
```

This compiles `sqlite3` from source using `node-gyp`, targeting the Node 18 ABI — which has prebuilt support via `prebuild-install`.

---

## Project Structure

```
datahub-standalone/
├── datahub.config.js     # DataHub server entry point (port, data path)
├── package.json          # Dependencies + pnpm Node 18 executionEnv
├── .npmrc                # pnpm: legacy-peer-deps, hoisted linker
├── Dockerfile            # Containerized runner (Node 18 Alpine)
├── docker-compose.yml    # Recommended way to run with persistent storage
└── datahub-data/         # Your mock data lives here (git-tracked)
```

---

## Prerequisites

- [Node.js](https://nodejs.org/) — any version (pnpm handles Node 18 internally)
- [pnpm](https://pnpm.io/) v8+
  ```bash
  npm install -g pnpm
  ```
- **For `sqlite3` compilation** (Windows): [Windows Build Tools](https://github.com/nodejs/node-gyp#on-windows)
  ```bash
  npm install -g windows-build-tools
  # or install "Desktop development with C++" in Visual Studio
  ```

---

## Installation (Local)

```bash
# 1. Clone and enter the project
git clone https://github.com/ahmadsakur/datahub-standalone.git
cd datahub-standalone

# 2. Install dependencies
pnpm install

# 3. Approve native build scripts (required on first install)
pnpm approve-builds
# → Select: es5-ext, sqlite3
# → Approve: y

# 4. Start the server
pnpm start
```

DataHub will be available at **http://localhost:5678**

> pnpm automatically fetches and uses **Node 18.20.4** for the `start` script — no manual Node version switching needed.

---

## Running with Docker (Recommended for Sharing/CI)

Docker is the easiest way to run DataHub without dealing with native compilation at all.

```bash
# Build and start
docker compose up --build

# Run in background
docker compose up --build -d

# Stop
docker compose down
```

DataHub will be available at **http://localhost:5678**

### Persistence

The `./datahub-data/` folder on your host machine is bind-mounted into the container at `/app/datahub-data`. Any mocks you create or edit through the DataHub UI are saved directly to this folder — they persist across container restarts and can be committed to git.

---

## Configuration

Edit [`datahub.config.js`](./datahub.config.js) to change the port or data directory:

```js
const DataHub = require("macaca-datahub");

const hub = new DataHub({
  port: 5678, // Port the server listens on
  store: "./datahub-data", // Directory where mock data is stored
});

hub.startServer().then(() => {
  console.log("DataHub ready on http://localhost:5678");
});
```

---

## Pointing Your Frontend at DataHub

Configure your frontend's API proxy to DataHub's address. Example for **Next.js** (`next.config.ts`):

```ts
async rewrites() {
  return [
    {
      source: '/api/:path*',
      destination: 'http://localhost:5678/api/:path*',
    },
  ];
},
```

Or configure your HTTP client base URL to `http://localhost:5678` in development.

---

## Credits

This project is a standalone wrapper around:

**[macacajs/macaca-datahub](https://github.com/macacajs/macaca-datahub)**
by the [Macaca.js](https://github.com/macacajs) team.

All mock server functionality, the web UI, scene management, and API documentation features are provided by the original package. This repo only adds the standalone runner, Docker setup, and Node.js compatibility workarounds.

---

## License

The underlying `macaca-datahub` package is licensed under the **MIT License**.
See the [original repository](https://github.com/macacajs/macaca-datahub) for details.
