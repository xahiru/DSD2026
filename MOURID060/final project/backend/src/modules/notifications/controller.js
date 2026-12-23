import { asyncHandler } from '../../utils/async-handler.js';
import { sendData } from '../../utils/response.js';
import * as service from './service.js';

export const list = asyncHandler(async (req, res) => {
  const query = req.validated.query;
  const result = await service.list(req.auth, query);
  sendData(res, result.rows, 200, { page: query.page, limit: query.limit, total: result.total });
});
export const markRead = asyncHandler(async (req, res) => sendData(res, await service.markRead(req.validated.params.id, req.auth)));
export const create = asyncHandler(async (req, res) => sendData(res, await service.create(req.validated.body), 201));
