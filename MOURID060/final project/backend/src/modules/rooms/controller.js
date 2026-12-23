import { asyncHandler } from '../../utils/async-handler.js';
import { sendData } from '../../utils/response.js';
import * as service from './service.js';

export const list = asyncHandler(async (req, res) => {
  const result = await service.list(req.validated.query);
  sendData(res, result.rows, 200, { page: req.validated.query.page, limit: req.validated.query.limit, total: result.total });
});
export const get = asyncHandler(async (req, res) => sendData(res, await service.get(req.validated.params.id)));
export const availability = asyncHandler(async (req, res) => sendData(res, await service.availability(req.validated.params.id, req.validated.query)));
export const create = asyncHandler(async (req, res) => sendData(res, await service.create(req.validated.body), 201));
export const update = asyncHandler(async (req, res) => sendData(res, await service.update(req.validated.params.id, req.validated.body)));
export const remove = asyncHandler(async (req, res) => {
  await service.remove(req.validated.params.id);
  res.status(204).end();
});
export const getFacilities = asyncHandler(async (req, res) => sendData(res, await service.getFacilities(req.validated.params.id)));
export const setFacilities = asyncHandler(async (req, res) => sendData(res, await service.setFacilities(req.validated.params.id, req.validated.body.facilities)));
