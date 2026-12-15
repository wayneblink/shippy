(author "dblink")
(why "Initialize Ship workspace")

(mount Std)

(open Std.Workspace)

(add
  (fn workspace () (returns Unit) (effects Graph)
    (do
      (let _ship_faker
        (app
          (PackageName "ship-faker")
          (~source (PackageSource.HandWritten (RelDir "apps/ship-faker")))))
      (protect (~branch Branch.Any) (~policy BranchPolicy.scratch))
      (protect
        (~branch (Branch.Exact BranchName.live))
        (~policy BranchPolicy.permissive))
      ())))
