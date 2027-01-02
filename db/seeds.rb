# Invented data for development, and for a new installation with DEMO_DATA=1. Any other one starts empty.
return unless Rails.env.development? || (ENV["DEMO_DATA"] == "1" && Owner.none?)

# All or nothing: an owner without the rest would stop a second try, and leave a public password behind.
ApplicationRecord.transaction(requires_new: true) do
  Owner.first || Owner.create!(password: "solo-para-desarrollo")
  next if Project.exists?

  this_monday = Iteration.monday_of(Date.current)
  project = lambda do |space, name, velocity, weeks_ago|
    Space.find_or_create_by!(name: space).projects.create!(name:, starting_velocity: velocity, began_on: this_monday - weeks_ago * 7)
  end

  clock_at = Data.define(:now)
  add = lambda do |owner, title, panel, points: nil, type: "feature", steps: [], at: Time.current, description: ""|
    clock = clock_at.new(now: at)
    id = Stories::UseCases::Create.new(clock:).call(owner.id, title:, panel:, points:, type:, description:, actor: Actor::OWNER).value!.story_id
    steps.each { |step| step.new(clock:).call(id, actor: Actor::OWNER).value! }
    id
  end
  started = [ Stories::UseCases::Start ]
  finished = [ *started, Stories::UseCases::Finish ]
  delivered = [ *finished, Stories::UseCases::Deliver ]
  accepted = [ *delivered, Stories::UseCases::Accept ]

  project.call("Personal", "Huerto", 5, 0)

  recipes = project.call("Personal", "Recetario", 3, 0)
  add.call(recipes, "Guardar una receta", "backlog", points: 2, steps: accepted)
  add.call(recipes, "Buscar por ingrediente", "backlog", points: 1, steps: started)
  add.call(recipes, "Ajustar las porciones", "backlog", points: 2)
  add.call(recipes, "Lista del súper", "backlog", points: 3)
  add.call(recipes, "Compartir una receta", "icebox")

  tasks = project.call("Empleo", "Mis pendientes", 6, 0)
  add.call(tasks, "Preparar la revisión del trimestre", "backlog", points: 2, steps: started)
  add.call(tasks, "Leer la guía de accesos", "backlog", type: "chore")
  add.call(tasks, "Proponer cómo medir los errores", "backlog", points: 3)

  cafe = project.call("Freelance", "Cafetería Nube", 8, 13)
  [ 3, 2, 1 ].each do |weeks_ago|
    at = (this_monday - weeks_ago * 7 + 2).in_time_zone.noon
    add.call(cafe, "Menú del día, parte #{4 - weeks_ago}", "backlog", points: 5, steps: accepted, at:)
    add.call(cafe, "Fotos de los productos, parte #{4 - weeks_ago}", "backlog", points: 3, steps: accepted, at:)
  end
  label = ->(story, *names) { names.each { |name| Stories::UseCases::AddLabel.new.call(story, text: name, actor: Actor::OWNER) } }
  label.call(add.call(cafe, "Ver el total antes de pagar", "backlog", points: 3, steps: accepted), "pagos")
  label.call(add.call(cafe, "Pagar con tarjeta guardada", "backlog", points: 3, steps: delivered,
                      description: "Quien ya guardó una tarjeta paga sin volver a escribirla."), "pagos", "necesita diseño")
  add.call(cafe, "El total no suma la propina", "backlog", type: "bug", steps: finished)
  repeat = add.call(cafe, "Repetir el último pedido", "backlog", points: 2, steps: started,
                    description: "Quien ya compró puede volver a pedir lo mismo con un toque, sin armar el pedido otra vez.")
  Stories::UseCases::WriteNote.new(clock: clock_at.new(now: 1.hour.ago)).call(repeat, body: "El total se calcula en el servidor, no en el teléfono.", actor: Actor::OWNER)
  Stories::UseCases::WriteNote.new.call(repeat, body: "Falta el caso de un producto agotado.", actor: Actor::OWNER)
  Stories::UseCases::AddTasks.new.call(repeat, actor: Actor::OWNER, text: <<~TEXT)
    - [x] Mostrar el último pedido en el inicio
    - [x] Copiar el pedido al carrito
    - [ ] Avisar si un producto está agotado
  TEXT
  label.call(repeat, "pedidos")

  # A gray sketch drawn here, so the seeds bring an image of their own and the drills carry its bytes.
  chunk = ->(kind, data) { [ data.bytesize ].pack("N") + kind + data + [ Zlib.crc32(kind + data) ].pack("N") }
  rows = Array.new(190) { |y| "\0" + Array.new(150) { |x| (30..120).cover?(x) && (12..178).cover?(y) ? "\xFF".b : "\xE0".b }.join }.join
  sketch = "\x89PNG\r\n\x1A\n".b + chunk.("IHDR", [ 150, 190, 8, 0, 0, 0, 0 ].pack("NNCCCCC")) + chunk.("IDAT", Zlib::Deflate.deflate(rows)) + chunk.("IEND", "")
  Stories::UseCases::AddImage.new.call(repeat, filename: "boceto-inicio.png", data: sketch, actor: Actor::OWNER)
  # And a logo: a white cup on its color.
  cup = ->(x, y) { ((16..40).cover?(x) && (22..46).cover?(y)) || ((41..48).cover?(x) && (26..38).cover?(y) && !((41..44).cover?(x) && (30..34).cover?(y))) }
  pixels = Array.new(128) { |y| "\0".b + Array.new(128) { |x| (cup.(x / 2, y / 2) ? [ 255, 255, 255 ] : [ 18, 84, 92 ]).pack("C3") }.join }.join
  cafe.put_logo("\x89PNG\r\n\x1A\n".b + chunk.("IHDR", [ 128, 128, 8, 2, 0, 0, 0 ].pack("NNCCCCC")) + chunk.("IDAT", Zlib::Deflate.deflate(pixels)) + chunk.("IEND", ""))
  ready = "Quien pidió recibe un aviso cuando su pedido está listo.\n\n- El aviso dice en qué barra recogerlo.\n- Se puede apagar en su cuenta."
  notify = add.call(cafe, "Avisar cuando el pedido está listo", "backlog", points: 5, description: ready)
  label.call(notify, "pedidos")
  # An agent replaced a text, so its story shows the one before and the drills carry it.
  Stories::UseCases::EditText.new.call(notify, field: "description", text: "Aviso de pedido listo.", was: ready, actor: Actor.agent("claude", name: "Claude", tool: "Claude Code"))
  label.call(add.call(cafe, "Cancelar un pedido antes de prepararlo", "backlog", points: 3), "pedidos")
  label.call(add.call(cafe, "Historial de pedidos", "backlog", points: 3), "pedidos")
  label.call(add.call(cafe, "Actualizar la pasarela de pagos", "backlog", type: "chore"), "pagos")
  label.call(add.call(cafe, "Propina sugerida", "backlog", points: 2), "pagos")
  add.call(cafe, "Cupones de bienvenida", "backlog", points: 3)
  [ "Pedidos para oficina", "Modo oscuro", "Programa de puntos" ].each { |title| add.call(cafe, title, "icebox") }
end
