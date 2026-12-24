import { asyncHandler } from '../../utils/async-handler.js';
import { sendData } from '../../utils/response.js';
import * as service from './service.js';

export const statistics = asyncHandler(async (_req, res) => sendData(res, await service.statistics()));
