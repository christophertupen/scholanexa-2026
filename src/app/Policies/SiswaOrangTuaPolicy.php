<?php

namespace App\Policies;

class SiswaOrangTuaPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik'];
}
