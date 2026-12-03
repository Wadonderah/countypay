const passwordPolicyError = (password) => {
  if (typeof password !== 'string' || password.length === 0) {
    return 'Password is required';
  }
  const byteLength = Buffer.byteLength(password, 'utf8');
  if (password.length < 12) {
    return 'Password must contain at least 12 characters';
  }
  if (byteLength > 72) {
    return 'Password must be at most 72 UTF-8 bytes';
  }
  if (/^(password|county.?pay|admin|qwerty|letmein)/i.test(password)) {
    return 'Choose a less common password';
  }
  return null;
};

module.exports = { passwordPolicyError };
