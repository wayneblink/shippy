(author "dblink")
(why "Starter app")

(mount Std)

(add
  (module App
    (fn greeting (doc "Greeting printed when the app runs.") ()
      (returns String) (effects) (errors)
      "hello from ship-faker")

    (fn (program) main (doc "Entry point.") ((_args (Std.Array String)))
      (returns Std.Exit) (effects Std.Console.Service) (errors)
      (do
        (Std.Console.Service.print (greeting))
        Std.Exit.Success))

    (test "greeting is stable"
      (#expect (== (greeting) "hello from ship-faker")))))
