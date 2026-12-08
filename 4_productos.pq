// ══════════════════════════════════════════
// Consulta: productos  (hoja "productos")
// ══════════════════════════════════════════
let
    Origen = Excel.Workbook(File.Contents(ruta_archivo), null, false),
    Hoja = Origen{[Item = "productos", Kind = "Sheet"]}[Data],
    EncabezadosPromovidos = Table.PromoteHeaders(Hoja, [PromoteAllScalars = true]),
    FilasEnBlancoQuitadas = Table.SelectRows(
        EncabezadosPromovidos,
        each not List.IsEmpty(List.RemoveMatchingItems(Record.FieldValues(_), {"", null}))
    ),

    // 2 productos cargados dos veces (filas idénticas)
    DuplicadosQuitados = Table.Distinct(FilasEnBlancoQuitadas),

    // 'precio' y 'activo' pasan a nombres que no se confunden con precio_unitario de ventas
    ColumnasRenombradas = Table.RenameColumns(DuplicadosQuitados, {
        {"precio", "precio_lista"},
        {"activo", "producto_activo"}
    }),

    // Mismas subcategorías escritas con otras mayúsculas: se unifican a la forma canónica
    SubcategoriaNormalizada = List.Accumulate(
        {
            {"notebooks", "Notebooks"},
            {"DISCOS EXTERNOS", "Discos externos"},
            {"networking", "Networking"},
            {"IMPRESORAS", "Impresoras"}
        },
        ColumnasRenombradas,
        (estado, par) => Table.ReplaceValue(estado, par{0}, par{1}, Replacer.ReplaceValue, {"subcategoria"})
    ),

    // 'Sí' y 'SI' = verdadero; 'No' = falso
    ActivoComoLogico = Table.TransformColumns(SubcategoriaNormalizada, {
        {"producto_activo", each List.Contains({"SÍ", "SI"}, Text.Upper(Text.Trim(_))), type logical}
    }),

    // costo y stock vacíos se conservan como nulos (ver README)
    TiposAsignados = Table.TransformColumnTypes(ActivoComoLogico, {
        {"id_producto", Int64.Type},
        {"nombre_producto", type text},
        {"id_categoria", Int64.Type},
        {"subcategoria", type text},
        {"precio_lista", Currency.Type},
        {"costo", Currency.Type},
        {"stock", Int64.Type},
        {"producto_activo", type logical}
    })
in
    TiposAsignados
