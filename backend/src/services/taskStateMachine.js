// Valid transitions: { from: { to: [allowedRoles] } }
const TRANSITIONS = {
  draft: {
    assigned: ['admin'],
  },
  assigned: {
    pending_review: ['teen', 'child'],
  },
  pending_review: {
    completed: ['admin'],
    assigned: ['admin'],     // reject path
  },
};

/**
 * Validate a task status transition.
 *
 * @param {string} currentStatus
 * @param {string} newStatus
 * @param {string} userRole
 * @param {object} [options]
 * @param {boolean} [options.requiresPhoto]
 * @param {string|null} [options.photoUrl]
 * @returns {{ valid: boolean, error?: string }}
 */
function validateTransition(currentStatus, newStatus, userRole, options = {}) {
  const allowed = TRANSITIONS[currentStatus];

  if (!allowed) {
    return { valid: false, error: `Unknown current status: ${currentStatus}` };
  }

  const allowedRoles = allowed[newStatus];

  if (!allowedRoles) {
    return {
      valid: false,
      error: `Transition from '${currentStatus}' to '${newStatus}' is not allowed`,
    };
  }

  if (!allowedRoles.includes(userRole)) {
    return {
      valid: false,
      error: `Role '${userRole}' cannot transition from '${currentStatus}' to '${newStatus}'`,
    };
  }

  // Photo requirement: checked when moving to pending_review
  if (newStatus === 'pending_review' && options.requiresPhoto && !options.photoUrl) {
    return {
      valid: false,
      error: 'Task requires a photo before submission',
    };
  }

  return { valid: true };
}

module.exports = { validateTransition };
