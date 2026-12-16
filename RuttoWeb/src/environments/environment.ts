import { environmentBase } from './environment.base';

/** Public production settings only; the DEV Maps key is supplied by a file replacement. */
export const environment = {
  ...environmentBase,
  mapsBrowserKey: '',
};
