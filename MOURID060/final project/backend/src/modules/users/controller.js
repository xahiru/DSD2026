import { asyncHandler } from '../../utils/async-handler.js';
import { sendData } from '../../utils/response.js';
import * as service from './service.js';

export const list = asyncHandler(async (req, res) => {
  const result = await service.list(req.validated.query);
  sendData(res, result.rows, 200, { page: req.validated.query.page, limit: req.validated.query.limit, total: result.total });
});
export const get = asyncHandler(async (req, res) => sendData(res, await service.get(req.validated.params.id)));
export const updateMe = asyncHandler(async (req, res) => sendData(res, await service.updateProfile(req.auth.userId, req.validated.body)));
export const update = asyncHandler(async (req, res) => sendData(res, await service.updateProfile(req.validated.params.id, req.validated.body)));
export const setStatus = asyncHandler(async (req, res) => sendData(res, await service.setStatus(req.validated.params.id, req.validated.body.account_status)));
export const setRole = asyncHandler(async (req, res) => sendData(res, await service.setRole(req.validated.params.id, req.validated.body.role_name)));
