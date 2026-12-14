// Cliente conectado al backend FastAPI + PostgreSQL de Farmacontrol.
let categorias = [];
let fabricantes = [];
let productos = [];
let lotes = [];
let compras = [];
let ventas = [];
let requiresWriteKey = false;
let activeFormType = null;

const moneda = new Intl.NumberFormat("es-MX", { style: "currency", currency: "MXN" });
const fechaCorta = new Intl.DateTimeFormat("es-MX", { day: "2-digit", month: "short", year: "numeric" });
const fechaHora = new Intl.DateTimeFormat("es-MX", {
  day: "2-digit",
  month: "short",
  hour: "2-digit",
  minute: "2-digit",
  hour12: false
});
const $ = (selector) => document.querySelector(selector);

function escapar(texto) {
  if (texto === null || texto === undefined) return "";
  return String(texto).replace(/[&<>"']/g, (caracter) => ({
    "&": "&amp;",
    "<": "&lt;",
    ">": "&gt;",
    '"': "&quot;",
    "'": "&#39;"
  })[caracter]);
}

function fechaLocal(valor, incluyeHora = false) {
  if (!valor) return "—";
  const texto = String(valor);
  const fecha = new Date(incluyeHora ? texto : `${texto.slice(0, 10)}T12:00:00`);
  if (Number.isNaN(fecha.getTime())) return escapar(texto);
  return incluyeHora ? fechaHora.format(fecha) : fechaCorta.format(fecha);
}

function estadoLote(lote) {
  const hoy = new Date();
  hoy.setHours(0, 0, 0, 0);
  const caducidad = new Date(`${String(lote.fechacaducidad).slice(0, 10)}T00:00:00`);
  const dias = Math.ceil((caducidad - hoy) / 86400000);
  if (lote.estado === "VENCIDO" || dias < 0) return { texto: "Vencido", clase: "status-danger", dias };
  if (lote.estado === "AGOTADO" || lote.disponibles === 0) return { texto: "Agotado", clase: "status-neutral", dias };
  if (lote.estado === "RETIRADO") return { texto: "Retirado", clase: "status-danger", dias };
  if (dias <= 90) return { texto: "Próximo a caducar", clase: "status-warning", dias };
  return { texto: "Disponible", clase: "status-blue", dias };
}

function etiquetaEstado(estado) {
  const texto = estado ? String(estado) : "—";
  const normalizado = texto.toLocaleLowerCase("es-MX");
  let clase = "status";
  if (["pendiente", "bajo stock", "próximo a caducar"].includes(normalizado)) clase = "status-warning";
  if (["anulada", "cancelada", "cancelado", "caducado", "vencido", "retirado"].includes(normalizado)) clase = "status-danger";
  if (["sin existencias", "inactivo", "agotado"].includes(normalizado)) clase = "status-neutral";
  if (["vigente", "disponible"].includes(normalizado)) clase = "status-blue";
  return `<span class="status ${clase === "status" ? "" : clase}">${escapar(texto)}</span>`;
}

function cargarFechaActual() {
  const ahora = new Date();
  $("#today-label").textContent = new Intl.DateTimeFormat("es-MX", {
    weekday: "short",
    day: "numeric",
    month: "short",
    year: "numeric"
  }).format(ahora);
}

function actualizarEstadoConexion(conectado, mensaje) {
  const dot = $("#db-status-dot");
  const label = $("#db-status-text");
  if (!dot || !label) return;
  dot.classList.toggle("is-offline", !conectado);
  label.textContent = mensaje;
}

async function apiJson(url, options = {}) {
  const response = await fetch(url, options);
  let data = null;
  try {
    data = await response.json();
  } catch {
    data = null;
  }
  if (!response.ok) {
    let mensaje = "Ocurrió un error al comunicarse con el servidor.";
    if (data && typeof data.detail === "string") {
      mensaje = data.detail;
    } else if (data && Array.isArray(data.detail) && data.detail.length > 0) {
      mensaje = data.detail.map((item) => item.msg || "Dato inválido").join(" ");
    }
    const err = new Error(mensaje);
    err.status = response.status;
    throw err;
  }
  return data;
}

function dibujarInicio() {
  const disponibles = productos.filter((p) => p.estado === "ACTIVO" && Number(p.existencias) > 0).length;
  const proximos = lotes
    .filter((l) => Number(l.disponibles) > 0 && estadoLote(l).dias >= 0 && estadoLote(l).dias <= 90)
    .sort((a, b) => String(a.fechacaducidad).localeCompare(String(b.fechacaducidad)));

  $("#metric-products").textContent = disponibles;
  $("#metric-expiring").textContent = proximos.length;
  $("#metric-sales").textContent = ventas.length;

  const lotesInicio = proximos.slice(0, 4);
  $("#dashboard-expiring").innerHTML = lotesInicio.length
    ? lotesInicio.map((lote) => `
      <div class="compact-row">
        <div>
          <span class="compact-primary">${escapar(lote.producto_nombre ?? "Producto")}</span>
          <span class="compact-secondary">Lote ${escapar(lote.numerolote)}</span>
        </div>
        <div class="compact-right">
          <strong class="warning-text">${fechaLocal(lote.fechacaducidad)}</strong>
          <small>${lote.disponibles} disponibles</small>
        </div>
      </div>`).join("")
    : `<div class="empty-state">No hay lotes próximos a caducar.</div>`;

  $("#dashboard-sales").innerHTML = ventas.length
    ? ventas.slice(0, 4).map((venta) => `
      <tr>
        <td>${fechaLocal(venta.fechahora, true)}</td>
        <td>${escapar((venta.productos || []).join(", ") || "Sin detalle")}</td>
        <td class="money">${moneda.format(venta.total)}</td>
        <td>${etiquetaEstado(venta.estado)}</td>
      </tr>`).join("")
    : `<tr><td colspan="4" class="empty-state">No hay ventas registradas.</td></tr>`;
}

function dibujarFiltroCategorias() {
  const select = $("#category-filter");
  const valorActual = select.value;
  select.innerHTML = `<option value="">Todas las categorías</option>` + categorias
    .map((c) => `<option value="${escapar(c.id)}">${escapar(c.nombre)}</option>`)
    .join("");
  select.value = valorActual;
}

function dibujarProductos() {
  const busqueda = $("#product-search").value.trim().toLocaleLowerCase("es-MX");
  const categoriaId = $("#category-filter").value;

  const filtrados = productos.filter((p) => {
    const coincideCategoria = !categoriaId || String(p.categoria_id) === categoriaId;
    const texto = [
      p.nombre,
      p.principioactivo,
      p.tipoproducto,
      p.presentacion,
      p.concentracion,
      p.unidadventa,
      p.contenido,
      p.fabricante_nombre,
      p.categoria_nombre
    ]
      .filter(Boolean)
      .join(" ")
      .toLocaleLowerCase("es-MX");
    return coincideCategoria && texto.includes(busqueda);
  });

  $("#products-table").innerHTML = filtrados.length
    ? filtrados.map((p) => {
      const fab = fabricantes.find((f) => f.id === p.fabricante_id);
      const cat = categorias.find((c) => c.id === p.categoria_id);
      const detalleFabricante = fab
        ? `<details class="reference-details"><summary>${escapar(fab.nombre)}</summary><div class="reference-popover"><span><b>País:</b> ${escapar(fab.pais || "No registrado")}</span>${fab.sitioweb ? `<span><b>Sitio web:</b> ${escapar(fab.sitioweb)}</span>` : ""}<span><b>Estado:</b> ${escapar(fab.estado)}</span></div></details>`
        : escapar(p.fabricante_nombre || "—");
      const detalleCategoria = cat
        ? `<details class="reference-details"><summary>${escapar(cat.nombre)}</summary><div class="reference-popover"><span>${escapar(cat.descripcion || "Sin descripción")}</span><span>Estado: ${escapar(cat.estado)}</span></div></details>`
        : escapar(p.categoria_nombre || "—");

      const colSubtipoA = p.tipo === "otro_producto" ? (p.tipoproducto || "Otro") : (p.principioactivo || "—");
      const colSubtipoB = p.tipo === "otro_producto" ? (p.unidadventa || "—") : (p.concentracion || "—");
      const recetaHtml = p.tipo === "medicamento"
        ? `<span class="rx-tag ${p.requierereceta ? "yes" : ""}">${p.requierereceta ? "Sí" : "No"}</span>`
        : `<span class="rx-tag">N/A</span>`;

      return `
        <tr>
          <td><span class="cell-main">${escapar(p.nombre)}</span><span class="cell-sub">ID #${escapar(p.id)} · ${escapar(p.existencias ?? 0)} disp.</span></td>
          <td>${escapar(colSubtipoA)}</td>
          <td>${escapar(p.presentacion)}</td>
          <td>${escapar(colSubtipoB)}</td>
          <td>${escapar(p.contenido || "—")}</td>
          <td>${detalleCategoria}</td>
          <td>${detalleFabricante}</td>
          <td class="price-cell money">${moneda.format(p.precioventa)}</td>
          <td>${recetaHtml}</td>
          <td>${etiquetaEstado(p.estado)}</td>
        </tr>`;
    }).join("")
    : `<tr><td colspan="10" class="empty-state">No se encontraron productos.</td></tr>`;

  $("#products-count").textContent = `${filtrados.length} de ${productos.length} productos`;
}

function dibujarLotes() {
  $("#lots-table").innerHTML = lotes.length
    ? lotes.map((lote) => {
      const estado = estadoLote(lote);
      return `
        <tr>
          <td><span class="cell-main">${escapar(lote.producto_nombre ?? "Producto")}</span></td>
          <td>${escapar(lote.numerolote)}</td>
          <td>${fechaLocal(lote.fechafabricacion)}</td>
          <td class="${estado.dias >= 0 && estado.dias <= 90 ? "warning-text" : ""}">${fechaLocal(lote.fechacaducidad)}</td>
          <td>${escapar(lote.cantidadrecibida)}</td>
          <td>${escapar(lote.disponibles)}</td>
          <td>${etiquetaEstado(estado.texto)}</td>
        </tr>`;
    }).join("")
    : `<tr><td colspan="7" class="empty-state">No hay lotes registrados.</td></tr>`;
  $("#lots-count").textContent = `${lotes.length} lotes`;
}

function dibujarCompras() {
  $("#purchases-table").innerHTML = compras.length
    ? compras.map((compra) => {
      const lotesLista = compra.lotes || [];
      return `
        <tr>
          <td>${fechaLocal(compra.fecha)}</td>
          <td class="money">${moneda.format(compra.subtotal)}</td>
          <td class="money">${moneda.format(compra.descuento)}</td>
          <td class="money">${moneda.format(compra.impuesto)}</td>
          <td class="price-cell money">${moneda.format(compra.total)}</td>
          <td>${etiquetaEstado(compra.estado)}</td>
          <td>${lotesLista.length ? `<details class="lots-details"><summary>${lotesLista.length} ${lotesLista.length === 1 ? "lote" : "lotes"}</summary><ul>${lotesLista.map((num) => `<li>${escapar(num)}</li>`).join("")}</ul></details>` : "Sin lotes asignados"}</td>
        </tr>`;
    }).join("")
    : `<tr><td colspan="7" class="empty-state">No hay compras registradas.</td></tr>`;
  $("#purchases-count").textContent = `${compras.length} compras`;
}

function dibujarVentas() {
  $("#sales-table").innerHTML = ventas.length
    ? ventas.map((venta) => `
      <tr>
        <td>${fechaLocal(venta.fechahora, true)}</td>
        <td>${escapar((venta.productos || []).join(", ") || "Sin detalle")}</td>
        <td class="money">${moneda.format(venta.subtotal)}</td>
        <td class="money">${moneda.format(venta.descuento)}</td>
        <td class="money">${moneda.format(venta.impuesto)}</td>
        <td class="price-cell money">${moneda.format(venta.total)}</td>
        <td>${escapar(venta.metodopago)}</td>
        <td>${etiquetaEstado(venta.estado)}</td>
      </tr>`).join("")
    : `<tr><td colspan="8" class="empty-state">No hay ventas registradas.</td></tr>`;
  $("#sales-count").textContent = `${ventas.length} ventas`;
}

const nombresVistas = {
  inicio: "Inicio",
  productos: "Productos",
  lotes: "Lotes",
  compras: "Compras",
  ventas: "Ventas"
};

function mostrarVista(nombre) {
  document.querySelectorAll(".view").forEach((vista) => {
    const activa = vista.id === `view-${nombre}`;
    vista.hidden = !activa;
    vista.classList.toggle("is-visible", activa);
  });
  document.querySelectorAll(".nav-item").forEach((boton) => {
    const activa = boton.dataset.view === nombre;
    boton.classList.toggle("is-active", activa);
    if (activa) boton.setAttribute("aria-current", "page");
    else boton.removeAttribute("aria-current");
  });
  $("#breadcrumb-current").textContent = nombresVistas[nombre] ?? "Inicio";
}

function renderCampoTexto(name, label, required = true, maxLen = 160, extraClass = "") {
  return `<label class="field ${extraClass}" for="f-${name}">${escapar(label)}<input id="f-${name}" name="${name}" type="text" maxlength="${maxLen}" ${required ? "required" : ""}></label>`;
}

function renderCampoNumero(name, label, min = "0", step = "0.01", defaultValue = "", extraClass = "") {
  return `<label class="field ${extraClass}" for="f-${name}">${escapar(label)}<input id="f-${name}" name="${name}" type="number" min="${min}" step="${step}" value="${escapar(defaultValue)}" required></label>`;
}

function renderCampoFecha(name, label, extraClass = "") {
  return `<label class="field ${extraClass}" for="f-${name}">${escapar(label)}<input id="f-${name}" name="${name}" type="date" required></label>`;
}

function renderSelectOpciones(name, label, opciones, extraClass = "") {
  return `<label class="field ${extraClass}" for="f-${name}">${escapar(label)}<select id="f-${name}" name="${name}" required>${opciones.map((op) => `<option value="${escapar(op.value)}">${escapar(op.label)}</option>`).join("")}</select></label>`;
}

function actualizarCamposSubtipo() {
  const tipoSelect = $("#f-tipo");
  if (!tipoSelect) return;
  const esMedicamento = tipoSelect.value === "medicamento";

  document.querySelectorAll("[data-subtype='medicamento']").forEach((el) => {
    el.classList.toggle("hidden-field", !esMedicamento);
    const input = el.querySelector("input, select");
    if (input && el.dataset.requiredWhenVisible === "true") {
      input.required = esMedicamento;
    }
  });

  document.querySelectorAll("[data-subtype='otro_producto']").forEach((el) => {
    el.classList.toggle("hidden-field", esMedicamento);
    const input = el.querySelector("input, select");
    if (input && el.dataset.requiredWhenVisible === "true") {
      input.required = !esMedicamento;
    }
  });
}

function setFormFeedback(mensaje, esError = false) {
  const fb = $("#dialog-feedback");
  fb.textContent = mensaje;
  fb.classList.toggle("is-error", esError);
}

function abrirFormulario(tipo) {
  activeFormType = tipo;
  const dialogo = $("#entry-dialog");
  const titulos = {
    productos: "Nuevo producto",
    lotes: "Nuevo lote",
    compras: "Nueva compra",
    ventas: "Nueva venta"
  };
  $("#dialog-title").textContent = titulos[tipo] || "Nuevo registro";
  setFormFeedback("Los datos se validan y guardan directamente en PostgreSQL.", false);

  const catOpts = categorias
    .filter((c) => c.estado === "ACTIVO")
    .map((c) => ({ value: c.id, label: c.nombre }));
  const fabOpts = fabricantes
    .filter((f) => f.estado === "ACTIVO")
    .map((f) => ({ value: f.id, label: f.nombre }));
  const prodActivosOpts = productos
    .filter((p) => p.estado === "ACTIVO")
    .map((p) => ({ value: p.id, label: `${p.nombre} (${moneda.format(p.precioventa)})` }));
  const prodTodosOpts = productos.map((p) => ({ value: p.id, label: `${p.nombre} — ${p.presentacion}` }));

  let html = "";
  if (tipo === "productos") {
    html = [
      renderCampoTexto("nombre", "Nombre del producto *", true, 120),
      renderSelectOpciones("tipo", "Tipo de producto *", [
        { value: "medicamento", label: "Medicamento" },
        { value: "otro_producto", label: "Otro producto" }
      ]),
      renderCampoTexto("presentacion", "Presentación *", true, 160),
      renderCampoTexto("contenido", "Contenido (ej. 20 tabletas)", false, 160),
      renderSelectOpciones("categoria_id", "Categoría *", catOpts.length ? catOpts : [{ value: "", label: "Sin categorías" }]),
      renderSelectOpciones("fabricante_id", "Fabricante *", fabOpts.length ? fabOpts : [{ value: "", label: "Sin fabricantes" }]),
      renderCampoNumero("precioventa", "Precio de venta (MXN) *", "0.01", "0.01", ""),
      renderSelectOpciones("estado", "Estado *", [
        { value: "ACTIVO", label: "ACTIVO" },
        { value: "INACTIVO", label: "INACTIVO" }
      ]),
      `<label class="field" for="f-principioactivo" data-subtype="medicamento" data-required-when-visible="true">Principio activo *<input id="f-principioactivo" name="principioactivo" type="text" maxlength="160" required></label>`,
      `<label class="field" for="f-concentracion" data-subtype="medicamento">Concentración<input id="f-concentracion" name="concentracion" type="text" maxlength="160"></label>`,
      `<label class="field" for="f-requierereceta" data-subtype="medicamento">¿Requiere receta?<select id="f-requierereceta" name="requierereceta"><option value="false">No</option><option value="true">Sí</option></select></label>`,
      `<label class="field hidden-field" for="f-tipoproducto" data-subtype="otro_producto" data-required-when-visible="true">Tipo específico *<input id="f-tipoproducto" name="tipoproducto" type="text" maxlength="60" placeholder="Ej. Material de curación"></label>`,
      `<label class="field hidden-field" for="f-unidadventa" data-subtype="otro_producto" data-required-when-visible="true">Unidad de venta *<input id="f-unidadventa" name="unidadventa" type="text" maxlength="30" placeholder="Ej. Pieza / Caja"></label>`
    ].join("");
  } else if (tipo === "lotes") {
    html = [
      renderSelectOpciones("producto_id", "Producto *", prodTodosOpts, "full"),
      renderCampoTexto("numerolote", "Número de lote * (ej. L2612-001)", true, 40),
      renderSelectOpciones("estado", "Estado *", [
        { value: "DISPONIBLE", label: "DISPONIBLE" },
        { value: "AGOTADO", label: "AGOTADO" },
        { value: "VENCIDO", label: "VENCIDO" },
        { value: "RETIRADO", label: "RETIRADO" }
      ]),
      renderCampoFecha("fechafabricacion", "Fecha de fabricación *"),
      renderCampoFecha("fechacaducidad", "Fecha de caducidad *"),
      renderCampoNumero("cantidadrecibida", "Unidades recibidas *", "1", "1", "10"),
      renderCampoNumero("disponibles", "Unidades disponibles *", "0", "1", "10")
    ].join("");
  } else if (tipo === "compras") {
    html = [
      renderSelectOpciones("producto_id", "Producto *", prodTodosOpts, "full"),
      renderCampoNumero("cantidad", "Cantidad *", "1", "1", "10"),
      renderCampoNumero("preciounitario", "Precio unitario de compra *", "0.01", "0.01", ""),
      renderCampoNumero("descuento", "Descuento (MXN)", "0", "0.01", "0.00"),
      renderSelectOpciones("estado", "Estado *", [
        { value: "RECIBIDA", label: "RECIBIDA" },
        { value: "PENDIENTE", label: "PENDIENTE" }
      ])
    ].join("");
  } else if (tipo === "ventas") {
    html = [
      renderSelectOpciones("producto_id", "Producto activo *", prodActivosOpts, "full"),
      renderCampoNumero("cantidad", "Cantidad *", "1", "1", "1"),
      renderCampoNumero("descuento", "Descuento (MXN)", "0", "0.01", "0.00"),
      renderSelectOpciones("metodopago", "Método de pago *", [
        { value: "EFECTIVO", label: "EFECTIVO" },
        { value: "TARJETA", label: "TARJETA" },
        { value: "TRANSFERENCIA", label: "TRANSFERENCIA" }
      ], "full")
    ].join("");
  }

  if (requiresWriteKey) {
    const savedKey = sessionStorage.getItem("farmacontrol_access_key") || "";
    html += `<label class="field full" for="f-access-key">Clave de acceso del servidor *<input id="f-access-key" name="access_key" type="password" value="${escapar(savedKey)}" autocomplete="off" required placeholder="Ingresa la clave proporcionada por el equipo"></label>`;
  }

  $("#dialog-fields").innerHTML = html;

  if (tipo === "productos") {
    $("#f-tipo").addEventListener("change", actualizarCamposSubtipo);
    actualizarCamposSubtipo();
  }

  dialogo.showModal();
}

let toastTimer;
function mostrarToast(mensaje, esError = false) {
  const toast = $("#toast");
  toast.textContent = mensaje;
  toast.classList.toggle("is-error", esError);
  toast.classList.add("is-visible");
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => toast.classList.remove("is-visible"), 3400);
}

async function cargarDatos() {
  try {
    const [cfg, cats, fabs, prods, lts, cmps, vts] = await Promise.all([
      apiJson("/api/config"),
      apiJson("/api/categorias"),
      apiJson("/api/fabricantes"),
      apiJson("/api/productos"),
      apiJson("/api/lotes"),
      apiJson("/api/compras"),
      apiJson("/api/ventas")
    ]);
    requiresWriteKey = Boolean(cfg?.requiresWriteKey);
    categorias = cats;
    fabricantes = fabs;
    productos = prods;
    lotes = lts;
    compras = cmps;
    ventas = vts;

    actualizarEstadoConexion(true, "Conectado a PostgreSQL");
    dibujarFiltroCategorias();
    dibujarInicio();
    dibujarProductos();
    dibujarLotes();
    dibujarCompras();
    dibujarVentas();
  } catch (err) {
    actualizarEstadoConexion(false, "Sin conexión con la BD");
    mostrarToast(err.message || "No se pudo conectar con el servidor.", true);
  }
}

async function enviarFormulario(evento) {
  evento.preventDefault();
  if (!activeFormType) return;

  const form = evento.target;
  const formData = new FormData(form);
  const submitBtn = $("#submit-dialog");
  submitBtn.disabled = true;
  submitBtn.textContent = "Guardando...";
  setFormFeedback("Enviando datos a PostgreSQL...", false);

  const headers = { "Content-Type": "application/json" };
  if (requiresWriteKey) {
    const key = String(formData.get("access_key") || "").trim();
    headers["X-Access-Key"] = key;
    sessionStorage.setItem("farmacontrol_access_key", key);
  }

  try {
    let endpoint = "";
    let payload = {};

    if (activeFormType === "productos") {
      endpoint = "/api/productos";
      const tipo = String(formData.get("tipo") || "medicamento");
      payload = {
        nombre: String(formData.get("nombre") || ""),
        presentacion: String(formData.get("presentacion") || ""),
        contenido: String(formData.get("contenido") || "") || null,
        precioventa: Number(formData.get("precioventa")),
        estado: String(formData.get("estado") || "ACTIVO"),
        categoria_id: Number(formData.get("categoria_id")),
        fabricante_id: Number(formData.get("fabricante_id")),
        tipo
      };
      if (tipo === "medicamento") {
        payload.principioactivo = String(formData.get("principioactivo") || "");
        payload.concentracion = String(formData.get("concentracion") || "") || null;
        payload.requierereceta = formData.get("requierereceta") === "true";
      } else {
        payload.tipoproducto = String(formData.get("tipoproducto") || "");
        payload.unidadventa = String(formData.get("unidadventa") || "");
      }
    } else if (activeFormType === "lotes") {
      endpoint = "/api/lotes";
      payload = {
        producto_id: Number(formData.get("producto_id")),
        numerolote: String(formData.get("numerolote") || "").trim().toUpperCase(),
        fechafabricacion: String(formData.get("fechafabricacion") || ""),
        fechacaducidad: String(formData.get("fechacaducidad") || ""),
        cantidadrecibida: Number(formData.get("cantidadrecibida")),
        disponibles: Number(formData.get("disponibles")),
        estado: String(formData.get("estado") || "DISPONIBLE")
      };
    } else if (activeFormType === "compras") {
      endpoint = "/api/compras";
      payload = {
        producto_id: Number(formData.get("producto_id")),
        cantidad: Number(formData.get("cantidad")),
        preciounitario: Number(formData.get("preciounitario")),
        descuento: Number(formData.get("descuento") || 0),
        estado: String(formData.get("estado") || "RECIBIDA")
      };
    } else if (activeFormType === "ventas") {
      endpoint = "/api/ventas";
      payload = {
        producto_id: Number(formData.get("producto_id")),
        cantidad: Number(formData.get("cantidad")),
        descuento: Number(formData.get("descuento") || 0),
        metodopago: String(formData.get("metodopago") || "EFECTIVO")
      };
    }

    await apiJson(endpoint, {
      method: "POST",
      headers,
      body: JSON.stringify(payload)
    });

    $("#entry-dialog").close();
    mostrarToast("Registro guardado en PostgreSQL correctamente.");
    await cargarDatos();
  } catch (err) {
    setFormFeedback(err.message || "Error al guardar el registro.", true);
  } finally {
    submitBtn.disabled = false;
    submitBtn.textContent = "Guardar";
  }
}

document.querySelectorAll("[data-view]").forEach((boton) => boton.addEventListener("click", () => mostrarVista(boton.dataset.view)));
document.querySelectorAll("[data-go-view]").forEach((boton) => boton.addEventListener("click", () => mostrarVista(boton.dataset.goView)));
document.querySelectorAll("[data-open-form]").forEach((boton) => boton.addEventListener("click", () => abrirFormulario(boton.dataset.openForm)));
$("#product-search").addEventListener("input", dibujarProductos);
$("#category-filter").addEventListener("change", dibujarProductos);
$("#close-dialog").addEventListener("click", () => $("#entry-dialog").close());
$("#cancel-dialog").addEventListener("click", () => $("#entry-dialog").close());
$("#entry-form").addEventListener("submit", enviarFormulario);

cargarFechaActual();
cargarDatos();
