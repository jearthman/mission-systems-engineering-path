# React + Vite

This template provides a minimal setup to get React working in Vite with HMR and some ESLint rules.

## Guides

- [Cesium Viewer Without Default Widgets (Deck.gl Ready)](./docs/cesium-viewer-no-widgets.md)
- [Getting Satellite TLE Data For Deck.gl](./docs/deckgl-tle-data.md)

Currently, two official plugins are available:

- [@vitejs/plugin-react](https://github.com/vitejs/vite-plugin-react/blob/main/packages/plugin-react) uses [Babel](https://babeljs.io/) (or [oxc](https://oxc.rs) when used in [rolldown-vite](https://vite.dev/guide/rolldown)) for Fast Refresh
- [@vitejs/plugin-react-swc](https://github.com/vitejs/vite-plugin-react/blob/main/packages/plugin-react-swc) uses [SWC](https://swc.rs/) for Fast Refresh

## React Compiler

The React Compiler is not enabled on this template because of its impact on dev & build performances. To add it, see [this documentation](https://react.dev/learn/react-compiler/installation).

## TypeScript

This project is configured to use TypeScript with React:

- Source files use `.tsx` in `src/`
- Build runs `tsc -b` before `vite build`
- ESLint is configured for TypeScript via [`typescript-eslint`](https://typescript-eslint.io)
