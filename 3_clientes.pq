// ══════════════════════════════════════════
// Consulta: clientes  (hoja "clientes")
// ══════════════════════════════════════════
let
    Origen = Excel.Workbook(File.Contents(ruta_archivo), null, false),
    Hoja = Origen{[Item = "clientes", Kind = "Sheet"]}[Data],
    EncabezadosPromovidos = Table.PromoteHeaders(Hoja, [PromoteAllScalars = true]),
    FilasEnBlancoQuitadas = Table.SelectRows(
        EncabezadosPromovidos,
        each not List.IsEmpty(List.RemoveMatchingItems(Record.FieldValues(_), {"", null}))
    ),

    // 4 clientes cargados dos veces (filas idénticas)
    DuplicadosQuitados = Table.Distinct(FilasEnBlancoQuitadas),

    ColumnaRenombrada = Table.RenameColumns(DuplicadosQuitados, {{"nombre", "nombre_cliente"}}),

    // 'minorista' y 'CORPORATIVO' pasan a la forma canónica del resto de los datos
    SegmentoNormalizado = List.Accumulate(
        {{"minorista", "Minorista"}, {"CORPORATIVO", "Corporativo"}},
        ColumnaRenombrada,
        (estado, par) => Table.ReplaceValue(estado, par{0}, par{1}, Replacer.ReplaceValue, {"segmento"})
    ),

    // Dos formatos en el origen: 'dd/mm/aaaa' (mayoría) y 'aaaa-mm-dd'.
    // Se prueba primero el ISO (inequívoco) y si falla se lee como día/mes/año en es-AR.
    FechaRegistroComoFecha = Table.TransformColumns(SegmentoNormalizado, {
        {"fecha_registro", each
            if _ = null then null
            else try Date.FromText(_, [Format = "yyyy-MM-dd", Culture = "en-US"])
                 otherwise Date.FromText(_, [Format = "dd/MM/yyyy", Culture = "es-AR"]),
         type nullable date}
    }),

    // Campos de texto opcionales: valor por defecto, sin eliminar al cliente
    EmailVacioReemplazado = Table.ReplaceValue(FechaRegistroComoFecha, null, "No informado", Replacer.ReplaceValue, {"email"}),
    CiudadVaciaReemplazada = Table.ReplaceValue(EmailVacioReemplazado, null, "No informada", Replacer.ReplaceValue, {"ciudad"}),
    SegmentoVacioReemplazado = Table.ReplaceValue(CiudadVaciaReemplazada, null, "Sin segmento", Replacer.ReplaceValue, {"segmento"}),

    TiposAsignados = Table.TransformColumnTypes(SegmentoVacioReemplazado, {
        {"id_cliente", Int64.Type},
        {"nombre_cliente", type text},
        {"email", type text},
        {"ciudad", type text},
        {"segmento", type text},
        {"fecha_registro", type date},
        {"id_territorio", Int64.Type}
    })
in
    TiposAsignados
