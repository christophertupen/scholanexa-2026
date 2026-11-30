<?php

namespace App\Policies;

class NilaiSemesterPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik', 'guru'];
}
