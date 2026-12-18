import std/unittest
import rui

proc sampleSource(): MemorySource =
  newMemorySource(
    @[
      "name", "team"],
    @[
      @[
        "Ada", "Engines"],
      @[
        "Alan", "Engines"],
      @[
        "Grace", "Compilers"],
      @[
        "Barbara", "Compilers"]])

proc layout(table: DataTable) =
  table.layoutPass()

suite "FilterModel":
  test "upserting and clearing one column preserves other filters":
    let source = sampleSource()
    let table = newDataTable(showFilter = false)
    table.bindSource(source)
    let model = newFilterModel()
    table.bindFilterModel(model)

    model.setFilter("team", foEquals, "Engines")
    model.setFilter("name", foContains, "a")
    table.layout()
    check source.count == 2

    model.setFilter("name", foContains, "ad")
    table.layout()
    check source.count == 1

    model.clearFilter("name")
    table.layout()
    check source.count == 2

  test "TextInput changes and clears only its bound column":
    let source = sampleSource()
    let table = newDataTable(showFilter = false)
    table.bindSource(source)
    let model = newFilterModel()
    model.setFilter("team", foEquals, "Engines")
    table.bindFilterModel(model)

    let input = newTextInput()
    input.bindFilterInput(model, "name", foContains)
    input.onChange("ad")
    table.layout()
    check source.count == 1

    input.onChange("")
    table.layout()
    check source.count == 2

  test "binding a model applies its filter to MemorySource after layout":
    let source = sampleSource()
    let table = newDataTable(showFilter = false)
    table.bindSource(source)
    let model = newFilterModel()
    model.setFilter("team", foEquals, "Compilers")

    table.bindFilterModel(model)
    table.layout()

    check source.count == 2
    check table.viewCount == 2