## Disposable spike: bind a search control to model state, then adapt it to a RowSource.
##
##   nim c -r -d:useGraphics examples/tutorial/filter_model_spike.nim

import rui

let source = newMemorySource(
  @[
    "name", "team", "score"],
  @[
    @["Ada", "Engines", "9"],
    @["Grace", "Compilers", "10"],
    @["Alan", "Engines", "8"],
    @["Edsger", "Compilers", "7"],
    @["Barbara", "Compilers", "9"],
    @["Margaret", "Engines", "10"]])
let filterModel = newFilterModel()

var search: TextInput
var table: DataTable

let root = ui:
  Padding(padding = EdgeInsets.all(16.0)):
    Column(spacing = 10.0, crossAxisAlignment = CrossAxisAlignment.stretch):
      search = TextInput(placeholder = "Search names...")
      Expanded():
        table = DataTable(
          columns = @[
            DataColumn(id: "name", title: "Name", width: 160.0),
            DataColumn(id: "team", title: "Team", width: 150.0),
            DataColumn(id: "score", title: "Score", width: 90.0)],
          visibleRows = 8,
          showFilter = false)

# The model is independent of both widgets and drives the source through helpers.
table.bindSource(source)
table.bindFilterModel(filterModel)
search.bindFilterInput(filterModel, "name", foContains)

let app = newApp("Filter model spike", 560, 400)
app.setRootWidget(root)
app.run()
