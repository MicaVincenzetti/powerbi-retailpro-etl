// ══════════════════════════════════════════
// Consulta: categorias  (hoja "categorias")
// ══════════════════════════════════════════
let
    Origen = Excel.Workbook(File.Contents(ruta_archivo), null, false),
    Hoja = Origen{[Item = "categorias", Kind = "Sheet"]}[Data],
    EncabezadosPromovidos = Table.PromoteHeaders(Hoja, [PromoteAllScalars = true]),
    FilasEnBlancoQuitadas = Table.SelectRows(
        EncabezadosPromovidos,
        each not List.IsEmpty(List.RemoveMatchingItems(Record.FieldValues(_), {"", null}))
    ),
    DuplicadosQuitados = Table.Distinct(FilasEnBlancoQuitadas),
    TiposAsignados = Table.TransformColumnTypes(DuplicadosQuitados, {
        {"id_categoria", Int64.Type},
        {"nombre_categoria", type text},
        {"descripcion", type text}
    })
in
    TiposAsignados
