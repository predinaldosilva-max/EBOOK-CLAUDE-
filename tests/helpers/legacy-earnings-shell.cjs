// Reopen the pre-assistant navigation for regression tests that exercise
// the retired finance UI and verify the historical data format.
module.exports = function legacyEarningsShell(html) {
  return html.replace(/<script src="js\/trip-(?:assistant|capture|ui)\.js"><\/script>/g, '');
};
