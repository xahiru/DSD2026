import { asyncHandler } from '../../utils/async-handler.js';
import { sendData } from '../../utils/response.js';
import * as service from './service.js';

export const create = asyncHandler(async (req, res) => sendData(res, await service.create(req.auth.userId, req.validated.body), 201));
export const list = asyncHandler(async (req, res) => {
  const query = req.validated.query;
  const result = req.auth.role === 'ADMIN'
    ? await service.listAll(query)
    : await service.listMine(req.auth.userId, query);
  sendData(res, result.rows, 200, { page: query.page, limit: query.limit, total: result.total });
});
export const get = asyncHandler(async (req, res) => sendData(res, await service.get(req.validated.params.id, req.auth)));
export const history = asyncHandler(async (req, res) => sendData(res, await service.history(req.validated.params.id, req.auth)));
export const cancel = asyncHandler(async (req, res) => sendData(res, await service.cancel(req.validated.params.id, req.auth.userId)));
export const setStatus = asyncHandler(async (req, res) => sendData(res, await service.setStatus(req.validated.params.id, req.auth.userId, req.validated.body.status)));
