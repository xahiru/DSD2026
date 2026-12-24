export function sendData(res, data, status = 200, meta) {
  return res.status(status).json(meta ? { data, meta } : { data });
}
