const app = require('../server/src/app');

module.exports = (req, res) => {
  const url = new URL(req.url, 'http://localhost');
  const path = url.searchParams.get('__webcuoi_api_path');
  url.searchParams.delete('__webcuoi_api_path');

  if (url.pathname === '/api/router' && path !== null) {
    url.pathname = `/api/${path}`;
  }

  req.url = url.pathname + url.search;
  return app(req, res);
};
