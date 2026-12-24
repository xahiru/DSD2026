import { asyncHandler } from '../../utils/async-handler.js';
import { sendData } from '../../utils/response.js';
import * as service from './service.js';

export const list = asyncHandler(async (req, res) => {
  const query = req.validated.query;
  const result = await service.list(req.auth, query);
  sendData(res, result.rows, 200, { page: query.page, limit: query.limit, total: result.total });
});
export const get = asyncHandler(async (req, res) => sendData(res, await service.get(req.validated.params.id, req.auth)));
export const create = asyncHandler(async (req, res) => sendData(res, await service.create(req.auth.userId, req.validated.body), 201));
export const update = asyncHandler(async (req, res) => sendData(res, await service.update(req.validated.params.id, req.auth, req.validated.body)));
export const assign = asyncHandler(async (req, res) => sendData(res, await service.assign(req.validated.params.id, req.auth.userId, req.validated.body.technician_id)));
export const listLogs = asyncHandler(async (req, res) => sendData(res, await service.listLogs(req.validated.params.id, req.auth)));
export const addLog = asyncHandler(async (req, res) => sendData(res, await service.addLog(req.validated.params.id, req.auth.userId, req.validated.body.action_description), 201));
