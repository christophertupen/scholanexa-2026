<?php

namespace App\Policies;

class MataPelajaranPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik'];
}
