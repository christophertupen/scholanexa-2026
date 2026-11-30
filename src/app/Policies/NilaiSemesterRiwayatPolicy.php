<?php

namespace App\Policies;

class NilaiSemesterRiwayatPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik', 'guru'];
}
