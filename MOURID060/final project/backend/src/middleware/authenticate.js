import { randomUUID } from 'node:crypto';
import jwt from 'jsonwebtoken';
import { config } from '../config/env.js';
import { appPool } from '../config/database.js';
import { HttpError } from '../utils/http-error.js';
import { setActorContext } from '../utils/actor-context.js';
import { withTransaction } from '../utils/transaction.js';

const revokedTokens = new Map();

export function revokeToken(jti, expiry) {
  const now = Math.floor(Date.now() / 1000);
  for (const [tokenId, expiresAt] of revokedTokens) {
    if (expiresAt <= now) revokedTokens.delete(tokenId);
  }
  if (revokedTokens.size >= 10_000) {
    throw new HttpError(503, 'LOGOUT_UNAVAILABLE', 'Session revocation is temporarily unavailable; retry shortly.');
  }
  revokedTokens.set(jti, expiry);
}

export function signAccessToken(userId) {
  return jwt.sign({}, config.JWT_SECRET, {
    algorithm: 'HS256',
    subject: String(userId),
    issuer: config.JWT_ISSUER,
    audience: config.JWT_AUDIENCE,
    expiresIn: config.JWT_TTL,
    jwtid: randomUUID(),
  });
}

export async function authenticate(req, _res, next) {
  try {
    const authorization = req.get('authorization');
    if (!authorization?.startsWith('Bearer ')) {
      throw new HttpError(401, 'AUTHENTICATION_REQUIRED', 'A valid bearer token is required.');
    }

    let token;
    try {
      token = jwt.verify(authorization.slice(7), config.JWT_SECRET, {
        algorithms: ['HS256'],
        issuer: config.JWT_ISSUER,
        audience: config.JWT_AUDIENCE,
      });
    } catch {
      throw new HttpError(401, 'INVALID_TOKEN', 'The access token is invalid or expired.');
    }

    const expiry = Number(token.exp);
    if (!token.sub || !token.jti) {
      throw new HttpError(401, 'INVALID_TOKEN', 'The access token is invalid or expired.');
    }
    if (expiry <= Math.floor(Date.now() / 1000)) {
      revokedTokens.delete(token.jti);
      throw new HttpError(401, 'INVALID_TOKEN', 'The access token is invalid or expired.');
    }
    if (revokedTokens.has(token.jti)) {
      throw new HttpError(401, 'INVALID_TOKEN', 'The access token is invalid or expired.');
    }

    let user;
    try {
      user = await withTransaction(appPool, async (client) => {
        await setActorContext(client, token.sub);
        const result = await client.query(
          `SELECT u.user_id, u.role_id, u.full_name, u.email, u.student_number,
                  u.account_status, r.role_name
             FROM university.users AS u
             JOIN university.roles AS r ON r.role_id = u.role_id
            WHERE u.user_id = $1`,
          [token.sub],
        );
        return result.rows[0];
      });
    } catch (error) {
      if (error.code === '42501') {
        throw new HttpError(401, 'ACCOUNT_UNAVAILABLE', 'The account is inactive or unavailable.');
      }
      throw error;
    }

    if (!user || user.account_status !== 'ACTIVE') {
      throw new HttpError(401, 'ACCOUNT_UNAVAILABLE', 'The account is inactive or unavailable.');
    }

    req.auth = {
      userId: String(user.user_id),
      role: user.role_name,
      tokenId: token.jti,
      tokenExpiry: expiry,
      user,
    };
    next();
  } catch (error) {
    next(error);
  }
}

export function requireRoles(...roles) {
  return (req, _res, next) => {
    if (!req.auth || !roles.includes(req.auth.role)) {
      return next(new HttpError(403, 'FORBIDDEN', 'Your account does not have permission for this operation.'));
    }
    next();
  };
}
