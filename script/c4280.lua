-- WX26-P1-006 スイート・テリトリー
-- 以下の２つから１つを選ぶ。
-- ①このターン、対戦相手のシグニの【自】能力は発動しない。
-- ②このターン、次とその次にあなたがダメージを受ける場合、代わりに手札を１枚捨てる。（手札が捨てられない場合は置き換えられない）
-- 《リコレクトアイコン》［４枚以上］追加でカードを３枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1)))
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      -- [の間] このターン、対戦相手のシグニの【自】能力は発動しない
      local e0=Effect.CreateEffect(e:GetHandler())
      e0:SetType(EFFECT_TYPE_FIELD)
      e0:SetCode(EFFECT_DISABLE_ABILITY)
      e0:SetTargetRange(0,LOCATION_SZONE)
      e0:SetTarget(function(e2,x) return x:IsSigni() end)
      e0:SetValue(ABILITY_AUTO)
      e0:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e0,tp)
    else
      -- [の間] 次とその次の2回、ダメージ代替（強制・手札がなくても回数消費 FAQ 2·3）
      local e0=Effect.CreateEffect(e:GetHandler())
      e0:SetType(EFFECT_TYPE_FIELD)
      e0:SetCode(EFFECT_DAMAGE_SUBSTITUTE)
      e0:SetProperty(EFFECT_FLAG_REPLACE_FORCED)
      e0:SetTargetRange(1,0)
      e0:SetLabel(2)
      e0:SetCost(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
        if chk==0 then return Duel.GetMatchingGroup(nil,tp2,LOCATION_HAND,0,nil):GetCount()>0 end
        aux.Discard(tp2,1)
      end)
      e0:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e0,tp)
    end
    if Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=4 then
      Duel.Draw(tp,3)
    end
  end)
  c:RegisterEffect(e1)
end
