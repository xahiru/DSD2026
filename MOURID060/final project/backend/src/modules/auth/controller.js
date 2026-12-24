import { asyncHandler } from '../../utils/async-handler.js';
import { sendData } from '../../utils/response.js';
import { revokeToken } from '../../middleware/authenticate.js';
import * as authService from './service.js';

export const register = asyncHandler(async (req, res) => {
  sendData(res, await authService.register(req.validated.body), 201);
});

export const login = asyncHandler(async (req, res) => {
  sendData(res, await authService.login(req.validated.body));
});

export const me = (req, res) => sendData(res, req.auth.user);

export const logout = (req, res) => {
  revokeToken(req.auth.tokenId, req.auth.tokenExpiry);
  res.status(204).end();
};
