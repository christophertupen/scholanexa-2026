<?php

namespace App\Policies;

class TahunAjaranPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik'];
}
