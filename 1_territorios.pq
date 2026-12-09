// ══════════════════════════════════════════
// Consulta: territorios  (hoja "territorios")
// ══════════════════════════════════════════
let
    Origen = Excel.Workbook(File.Contents(ruta_archivo), null, false),
    Hoja = Origen{[Item = "territorios", Kind = "Sheet"]}[Data],
    EncabezadosPromovidos = Table.PromoteHeaders(Hoja, [PromoteAllScalars = true]),
    FilasEnBlancoQuitadas = Table.SelectRows(
        EncabezadosPromovidos,
        each not List.IsEmpty(List.RemoveMatchingItems(Record.FieldValues(_), {"", null}))
    ),
    DuplicadosQuitados = Table.Distinct(FilasEnBlancoQuitadas),
    TiposAsignados = Table.TransformColumnTypes(DuplicadosQuitados, {
        {"id_territorio", Int64.Type},
        {"region", type text},
        {"pais", type text},
        {"zona", type text}
    })
in
    TiposAsignados
