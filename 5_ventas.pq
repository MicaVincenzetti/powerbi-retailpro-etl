// ══════════════════════════════════════════
// Consulta: ventas  (hoja "ventas", tabla de hechos)
// ══════════════════════════════════════════
let
    Origen = Excel.Workbook(File.Contents(ruta_archivo), null, false),
    Hoja = Origen{[Item = "ventas", Kind = "Sheet"]}[Data],
    EncabezadosPromovidos = Table.PromoteHeaders(Hoja, [PromoteAllScalars = true]),
    FilasEnBlancoQuitadas = Table.SelectRows(
        EncabezadosPromovidos,
        each not List.IsEmpty(List.RemoveMatchingItems(Record.FieldValues(_), {"", null}))
    ),

    // 28 ventas cargadas dos veces (filas idénticas): contarían el ingreso doble
    DuplicadosQuitados = Table.Distinct(FilasEnBlancoQuitadas),

    ColumnasRenombradas = Table.RenameColumns(DuplicadosQuitados, {
        {"canal", "canal_venta"},
        {"descuento", "descuento_pct"}
    }),

    // ONLINE / online / Online -> Online (lo mismo para Tienda y Corporativo)
    CanalNormalizado = Table.TransformColumns(ColumnasRenombradas, {
        {"canal_venta", each Text.Proper(Text.Trim(_)), type nullable text}
    }),
    CanalVacioReemplazado = Table.ReplaceValue(CanalNormalizado, null, "No informado", Replacer.ReplaceValue, {"canal_venta"}),

    // Texto 'dd/mm/aaaa' (mayoría) o 'aaaa-mm-dd': se prueba el ISO y si falla, día/mes/año en es-AR
    FechaVentaComoFecha = Table.TransformColumns(CanalVacioReemplazado, {
        {"fecha_venta", each
            try Date.FromText(_, [Format = "yyyy-MM-dd", Culture = "en-US"])
            otherwise Date.FromText(_, [Format = "dd/MM/yyyy", Culture = "es-AR"]),
         type date}
    }),

    // Tres formatos: '15:08', '22:31:49' y '11:57 AM'
    HoraVentaComoHora = Table.TransformColumns(FechaVentaComoFecha, {
        {"hora_venta", each if _ = null then null else Time.FromText(_, [Culture = "en-US"]), type nullable time}
    }),

    // Total vacío: se recalcula con cantidad * precio_unitario * (1 - descuento)
    TotalCompletado = Table.AddColumn(HoraVentaComoHora, "total_calc", each
        if [total_venta] <> null then [total_venta]
        else Number.Round([cantidad] * [precio_unitario] * (1 - [descuento_pct]), 2), type number),
    TotalOriginalQuitado = Table.RemoveColumns(TotalCompletado, {"total_venta"}),
    TotalRenombrado = Table.RenameColumns(TotalOriginalQuitado, {{"total_calc", "total_venta"}}),

    ColumnasOrdenadas = Table.ReorderColumns(TotalRenombrado, {
        "id_venta", "fecha_venta", "hora_venta", "id_cliente", "id_producto",
        "cantidad", "precio_unitario", "descuento_pct", "total_venta", "canal_venta"
    }),

    TiposAsignados = Table.TransformColumnTypes(ColumnasOrdenadas, {
        {"id_venta", Int64.Type},
        {"fecha_venta", type date},
        {"hora_venta", type time},
        {"id_cliente", Int64.Type},
        {"id_producto", Int64.Type},
        {"cantidad", Int64.Type},
        {"precio_unitario", Currency.Type},
        {"descuento_pct", Percentage.Type},
        {"total_venta", Currency.Type},
        {"canal_venta", type text}
    })
in
    TiposAsignados
