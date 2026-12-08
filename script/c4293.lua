-- WX26-P1-026 ゆうしょうあーや！Ⅲ
-- 【自】：対戦相手のシグニ１体がアタックしたとき、そのシグニの正面の、中身が＜トリック＞のシグニである【マジックボックス】１つを表向きにしトラッシュに置いてもよい。そのカードとアタックしたシグニがどちらも【ライフバースト】を持っているか、どちらも【ライフバースト】を持っていない場合、そのアタックを無効にし、ターン終了時まで、このルリグはこの能力を失う。
-- 【起】《ゲーム１回》ホログラフ《青×0》：あなたは【ホログラフ】１つを得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x and x:GetControler()~=tp and x:IsSigni()
  end)
  e1:SetOperation(function(e,tp,eg)
    local atk=eg:GetFirst()
    if not atk or not atk:IsLocation(LOCATION_SZONE) then return end
    local fz=Duel.GetFrontZone(atk:GetZone())
    if not fz then return end
    local mb=Duel.GetMagicBox(fz)
    if not mb or not aux.ClassFilter(0,RACE_TRICK)(mb) then return end
    if not Duel.SelectYesNo(tp) then return end
    Duel.TrashMagicBox(mb)
    if mb:IsLifeBurst()==atk:IsLifeBurst() then
      Duel.NegateAttack()
      Duel.LoseAbility(e,RESET_PHASE+PHASE_END)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    -- 【ホログラフ】(WX26-P1-TK01B): 対戦相手のルリグ１体がアタックしたとき、両者デッキの一番上を公開。
    -- どちらもLBを持つか、どちらもLBを持たない場合、そのアタックを無効にし、これを取り除く。
    local hg=Effect.CreateEffect(e:GetHandler())
    hg:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    hg:SetCode(EVENT_ATTACK)
    hg:SetCondition(function(e2,tp2,eg)
      local x=eg:GetFirst()
      return x and x:GetControler()~=tp2 and x:IsType(TYPE_LRIG)
    end)
    hg:SetOperation(function(e2,tp2)
      local my=aux.RevealTop(tp2,1):GetFirst()
      local op=aux.RevealTop(1-tp2,1):GetFirst()
      if my and op and my:IsLifeBurst()==op:IsLifeBurst() then
        Duel.NegateAttack()
        Duel.LoseAbility(e2,0)
      end
    end)
    Duel.RegisterEffect(hg,tp)
  end)
  c:RegisterEffect(e2)
end
