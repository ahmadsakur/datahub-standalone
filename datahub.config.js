const DataHub = require("macaca-datahub");

const hub = new DataHub({ port: 5678, store: "./datahub-data" });

hub.startServer().then(() => {
  console.log("DataHub ready on http://localhost:5678");
});
