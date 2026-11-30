<?php

namespace App\Policies;

class GuruMataPelajaranPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik'];
}
