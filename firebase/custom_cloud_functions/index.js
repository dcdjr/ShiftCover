const admin = require("firebase-admin/app");
admin.initializeApp();

const coverageTimeChecks = require("./coverage_time_checks.js");
exports.coverageTimeChecks = coverageTimeChecks.coverageTimeChecks;
const onCoverageRequestWrite = require("./on_coverage_request_write.js");
exports.onCoverageRequestWrite = onCoverageRequestWrite.onCoverageRequestWrite;
